import Darwin
import Foundation
import PushPress

@main
struct PushPressCLI {
    static func main() async {
        do {
            let arguments = try Arguments(Array(CommandLine.arguments.dropFirst()))
            try await run(arguments)
        } catch {
            if CommandLine.arguments.contains("--json"), let data = try? JSONSerialization.data(withJSONObject: ["error": error.localizedDescription], options: [.sortedKeys]) {
                FileHandle.standardError.write(data + Data("\n".utf8))
            } else {
                FileHandle.standardError.write(Data("Error: \(error.localizedDescription)\n".utf8))
            }
            exit(1)
        }
    }

    static func run(_ args: Arguments) async throws {
        if args.command == "help" || args.has("help") { print(help); return }
        if args.command == "plan-save" {
            let gym = try args.require("gym")
            let label = try args.require("label")
            try PlanStore().save(planID: args.require("plan"), label: label, gym: gym, profile: args.profile)
            try output(["status": "plan_label_saved", "label": label, "profile": args.profile], json: args.json,
                       text: "Saved plan label '\(label)' for profile '\(args.profile)' locally. No network request made.")
            return
        }
        let vault = SessionVault()
        if args.command == "logout" {
            try vault.delete(profile: args.profile)
            try output(["status": "local_session_deleted", "profile": args.profile], json: args.json,
                       text: "Removed the local Keychain session. Server-side revocation is not implemented.")
            return
        }
        if args.command == "login" {
            let gym = try args.require("gym")
            let email = try args.require("email")
            guard let url = URL(string: gym.contains("://") ? gym : "https://\(gym).pushpress.com") else { throw CLIError("Invalid gym URL.") }
            let client = try PushPressClient(gymURL: url)
            let password: String
            if args.has("password-stdin") {
                guard let input = readLine() else { throw CLIError("No password received on stdin.") }
                password = input
            } else if let input = ProcessInfo.processInfo.environment["PUSHPRESS_PASSWORD"] {
                password = input
            } else {
                guard isatty(STDIN_FILENO) != 0, let input = getpass("Password: ") else {
                    throw CLIError("Use an interactive terminal, --password-stdin, or PUSHPRESS_PASSWORD.")
                }
                password = String(cString: input)
            }
            let session = try await client.login(email: email, password: password)
            try vault.save(session, profile: args.profile)
            try output(["status": "logged_in", "profile": args.profile, "gym": url.host ?? "",
                        "userUUID": session.userUUID], json: args.json, text: "Logged in to \(url.host ?? gym). Tokens saved in Keychain profile '\(args.profile)'.")
            return
        }

        let session = try vault.load(profile: args.profile)
        let client = try PushPressClient(gymURL: session.gymURL, session: session)
        switch args.command {
        case "credits":
            let passes = try await client.subscriptions().filter { args.has("all") || ($0.active && $0.status == "active") }
            let text = passes.map { pass in
                "\(pass.uuid)  \(pass.plan.name)  remaining: \(pass.currentPeriodUsage.map { String($0.available) } ?? "unknown")  status: \(pass.status)  term: \(pass.startDate) → \(pass.endDate)"
            }.joined(separator: "\n")
            try output(passes, json: args.json, text: text.isEmpty ? "No active passes." : text)
        case "billing":
            let methods = try await client.billingMethods().filter { $0.isActive && !$0.isDeleted }
            try output(methods, json: args.json, text: methods.map { "\($0.uuid)  \($0.billingBrand ?? "Saved method") ending \($0.billingLastFour ?? "unknown")" }.joined(separator: "\n"))
        case "classes":
            let date = try args.require("date")
            var classes = try await client.classes(on: date)
            if let title = args.value("title") { classes = classes.filter { $0.title.localizedCaseInsensitiveContains(title) } }
            try output(classes, json: args.json, text: classes.map { "\($0.uuid)  \($0.title)  raw time: \($0.startDateTime)  spots: \($0.spotsAvailable)/\($0.attendanceCap)" }.joined(separator: "\n"))
        case "class":
            let details = try await client.classDetails(id: args.require("id"))
            try output(details, json: args.json, text: classSummary(details))
        case "reservations":
            let reservations = try await client.upcomingReservations()
            try output(reservations, json: args.json, text: reservations.map { "\($0.uuid)  \($0.reservationTitle ?? "")  class: \($0.calendarItemUuid ?? "unknown")  \($0.rawStatus ?? "")" }.joined(separator: "\n"))
        case "plan":
            let plan = try await client.plan(id: planID(args, session: session))
            try output(plan, json: args.json, text: "\(plan.name) (\(plan.planUuid))\n" + plan.prices.map { "\($0.planPriceUuid)  \($0.amount) + setup \($0.setupFee)" }.joined(separator: "\n"))
        case "purchase-10":
            try await purchase(args, client: client, session: session)
        case "cancel":
            let reservationID = try args.require("reservation")
            let classID = try args.require("class")
            if args.has("confirm") {
                let result = try await client.cancelReservation(reservationID: reservationID, classID: classID)
                try output(result, json: args.json, text: "Cancellation independently verified for reservation: \(result.reservationID)")
            } else {
                let preview = try await client.prepareCancellation(reservationID: reservationID, classID: classID)
                try output(preview, json: args.json,
                           text: "\(preview.title) — \(preview.classStart.formatted(.iso8601)) (\(preview.gymTimezone))\nLate-cancel window begins: \(preview.lateCancellationBegins.formatted(.iso8601))\nOutside the late-cancel window. Preview only; add --confirm to cancel this exact reservation.")
            }
        case "book":
            let classID = try args.require("class")
            let subscriptionID = try args.require("subscription")
            if args.has("confirm") {
                let result = try await client.book(classID: classID, subscriptionID: subscriptionID)
                try output(result, json: args.json, text: "Booked. Reservation: \(result.uuid)")
            } else {
                let details = try await client.classDetails(id: classID)
                let passes = try await client.subscriptions()
                guard let pass = passes.first(where: { $0.uuid == subscriptionID }) else { throw CLIError("Subscription not found for this user.") }
                try output(BookingPreview(details: details, subscription: pass), json: args.json,
                           text: "\(classSummary(details))\nPass: \(pass.plan.name) (\(pass.uuid)), remaining: \(pass.currentPeriodUsage?.available ?? 0)\nPreview only. Add --confirm to book.")
            }
        default: throw CLIError("Unknown command.")
        }
    }

    private static func purchase(_ args: Arguments, client: PushPressClient, session: Session) async throws {
        if args.has("acknowledge-duplicate") && !args.has("confirm") { throw CLIError("--acknowledge-duplicate requires --confirm.") }
        let authorization: PurchaseAuthorization?
        if args.has("confirm") {
            let amount = try args.require("max-total")
            guard amount.range(of: #"^[0-9]+(?:\.[0-9]{1,2})?$"#, options: .regularExpression) != nil,
                  let maximum = Decimal(string: amount, locale: Locale(identifier: "en_US_POSIX")) else {
                throw CLIError("--max-total must be a nonnegative amount in major currency units (for example 520.00).")
            }
            let currency = try args.require("currency").uppercased()
            guard currency.range(of: #"^[A-Z]{3}$"#, options: .regularExpression) != nil else { throw CLIError("--currency must be a three-letter currency code.") }
            authorization = PurchaseAuthorization(maximumTotal: maximum, currency: currency, acknowledgeDuplicatePlan: args.has("acknowledge-duplicate"))
        } else { authorization = nil }
        let quote = try await client.prepareTenClassPassPurchase(planID: planID(args, session: session), billingID: args.require("billing"), priceID: args.value("price"))
        guard let authorization else {
            try output(quote, json: args.json, text: "\(quote.plan.name)\nTotal: \(quote.invoice.total) \(quote.invoice.currency)\nBilling: \(quote.billing.uuid), ending \(quote.billing.billingLastFour ?? "unknown")\nPreview only. To purchase, add --confirm --max-total <amount> --currency <code>.")
            return
        }
        let outcome = try await client.purchase(quote, authorization: authorization)
        switch outcome {
        case .requiresDuplicateConfirmation(let duplicate):
            try output(DuplicateOutput(status: "duplicate_confirmation_required", duplicate: duplicate), json: args.json,
                       text: "\(duplicate.message)\nNo completed purchase result was returned. To intentionally buy another pass, rerun with --confirm, the same spending limit, and --acknowledge-duplicate.")
            exit(3)
        case .purchased(let result):
            try output(result, json: args.json, text: "Purchased. New subscription: \(result.uuid)\nAmount: \(result.amount) \(quote.invoice.currency); limit: \(result.limitCheckins) sessions.\nRun credits to refresh remaining sessions.")
        }
    }

    private static func planID(_ args: Arguments, session: Session) throws -> String {
        try args.resolvePlan(gymURL: session.gymURL, store: PlanStore())
    }

    private static func output<T: Encodable>(_ value: T, json: Bool, text: String) throws {
        if json {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            encoder.dateEncodingStrategy = .iso8601
            print(String(decoding: try encoder.encode(value), as: UTF8.self))
        } else { print(text) }
    }

    private static func classSummary(_ details: ClassDetails) -> String {
        "\(details.title) (\(details.uuid))\nRaw gym time: \(details.rawStartTime) → \(details.rawEndTime)\nAvailable spots: \(details.spotsAvailable) of \(details.attendanceCap); unavailable slots: \(details.slotsUnavailable)."
    }

    private struct BookingPreview: Encodable { let details: ClassDetails; let subscription: Subscription }
    private struct DuplicateOutput: Encodable { let status: String; let duplicate: DuplicatePlan }

    private static let help = """
    pushpress — PushPress library CLI (macOS)

    login        --gym <subdomain|https://gym.pushpress.com> --email <email> [--password-stdin]
    logout       Delete the local Keychain session (not server-side revocation)
    credits      [--all] Show each pass separately, including exhausted active passes
    billing      List active saved billing methods and their IDs
    classes      --date YYYY-MM-DD [--title <substring>]
    class        --id <calendar-item-uuid>
    reservations List upcoming reservations for reconciliation
    plan-save    --gym <subdomain|https://gym.pushpress.com> --label <label> --plan <plan-id>
    plan         (--plan-label <label> | --plan <plan-id>)
    purchase-10  --billing <billing-uuid> (--plan-label <label> | --plan <plan-id>) [--price <uuid>]
                 [--confirm --max-total <amount> --currency <code>] [--acknowledge-duplicate]
    book         --class <calendar-item-uuid> --subscription <subscription-uuid> [--confirm]

    cancel       --reservation <reservation-uuid> --class <calendar-item-uuid> [--confirm]

    All commands accept --profile <name> (default: default), --json, and --help.
    purchase-10, book and cancel are previews unless --confirm is supplied.
    plan-save stores a label locally, scoped to gym and profile; it never logs in or calls the network.
    Labels are case-sensitive. Saving the same label replaces it within that gym/profile.
    Config: ~/Library/Application Support/PushPressCLI/plans.json (or PUSHPRESS_CONFIG_DIR/plans.json).
    Plan selection is always explicit; no built-in offer or account fallback exists.
    Passwords are read without echo, from stdin with --password-stdin, or from PUSHPRESS_PASSWORD.
    Tokens are stored in macOS Keychain; passwords and tokens are not printed.
    cancel requires a matching owned confirmed reservation and a verified early-cancellation window.
    Late cancellation, waitlist removal and unknown cancellation policies are not supported.
    No automatic retries of purchases/bookings/cancellations; token refresh and new-card setup are not implemented.
    Exit codes: 0 success/preview, 1 error, 3 duplicate-plan confirmation required.
    """
}
