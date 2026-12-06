import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

public actor PushPressClient {
    private let gymURL: URL
    private let transport: any HTTPTransport
    private let apiURL = URL(string: "https://api.pushpress.com")!
    private var session: Session?
    private var generation = 0
    private var quotes: [UUID: PurchaseQuote] = [:]
    private var bookingsInFlight: Set<String> = []
    private var cancellationAttempts: Set<String> = []

    public init(gymURL: URL, session: Session? = nil,
                transport: any HTTPTransport = URLSessionTransport()) throws {
        guard gymURL.scheme == "https", let host = gymURL.host,
              host.hasSuffix(".pushpress.com"), host != "api.pushpress.com", host != "trainapi.pushpress.com",
              gymURL.user == nil, gymURL.password == nil, gymURL.port == nil,
              gymURL.query == nil, gymURL.fragment == nil, ["", "/"].contains(gymURL.path) else {
            throw PushPressError.invalidInput("Use an HTTPS gym origin such as https://strongfriends.pushpress.com.")
        }
        if let session, session.gymURL.host != host || session.gymURL.scheme != "https" {
            throw PushPressError.invalidInput("The stored session belongs to a different gym.")
        }
        if let session {
            try Self.validateID(session.clientUUID)
            try Self.validateID(session.userUUID)
            try Self.validateID(session.clientUserUUID)
            guard !session.accessToken.isEmpty else { throw PushPressError.notAuthenticated }
        }
        self.gymURL = gymURL
        self.session = session
        self.transport = transport
    }

    public func authenticatedSession() -> Session? { session }

    @discardableResult
    public func login(email: String, password: String) async throws -> Session {
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, !password.isEmpty else {
            throw PushPressError.invalidInput("Email and password are required.")
        }
        let before = generation
        let page = try await bootstrap()
        try Self.validateID(page.client.uuid)
        guard let publicToken = page.publicToken, !publicToken.isEmpty else {
            throw PushPressError.invalidResponse("purchase page has no public token")
        }
        let result: LoginData = try await graphQL("Login", variables: ["input": [
            "clientUuid": page.client.uuid, "email": email, "password": password,
        ]], token: publicToken)
        let profile: ProfileData = try await graphQL("GetLoggedInProfileLogin", variables: [:], token: result.login.accessToken)
        guard generation == before else { throw PushPressError.sessionChanged }
        let newSession = Session(gymURL: gymURL, clientUUID: page.client.uuid,
                                 userUUID: profile.getLoggedInProfile.userUuid,
                                 clientUserUUID: result.login.clientUserUuid,
                                 accessToken: result.login.accessToken, refreshToken: result.login.refreshToken,
                                 expiresAt: Self.expiration(of: result.login.accessToken))
        generation += 1
        quotes.removeAll()
        session = newSession
        return newSession
    }

    public func clearSession() {
        generation += 1
        session = nil
        quotes.removeAll()
    }

    public func subscriptions() async throws -> [Subscription] {
        try await subscriptions(for: requireSession())
    }

    public func classes(on date: String) async throws -> [CalendarItem] {
        try Self.validateDate(date)
        let session = try requireSession()
        var items: [CalendarItem] = []
        for page in 1...100 {
            let response: CalendarEnvelope = try await get("/v2/calendar/items/range", query: [
                .init(name: "date", value: date), .init(name: "type", value: "class"),
                .init(name: "expand", value: "coaches"), .init(name: "page", value: String(page)),
                .init(name: "limit", value: "200"),
            ], token: session.accessToken)
            guard response.data.page == page else { throw PushPressError.invalidResponse("calendar pagination did not advance") }
            items += response.data.data
            if !response.data.hasMore { return items }
        }
        throw PushPressError.invalidResponse("calendar exceeded 100 pages")
    }

    public func classDetails(id: String) async throws -> ClassDetails {
        try await classDetails(id: id, session: requireSession())
    }

    public func upcomingReservations() async throws -> [Reservation] {
        let data: ReservationsData = try await graphQL("GetUpcomingReservations", variables: [:], token: requireSession().accessToken)
        return data.reservations
    }

    public func book(classID: String, subscriptionID: String) async throws -> Reservation {
        let session = try requireSession()
        let before = generation
        guard bookingsInFlight.insert(classID).inserted else {
            throw PushPressError.invalidInput("A booking for this class is already in progress.")
        }
        defer { bookingsInFlight.remove(classID) }
        let details = try await classDetails(id: classID, session: session)
        guard details.spotsAvailable > 0 else { throw PushPressError.invalidInput("The class has no available spots.") }
        let passes = try await subscriptions(for: session)
        guard let pass = passes.first(where: { $0.uuid == subscriptionID }), pass.active,
              pass.status == "active", let usage = pass.currentPeriodUsage, usage.available > 0 else {
            throw PushPressError.invalidInput("Choose an active subscription belonging to this user with remaining sessions.")
        }
        guard generation == before else { throw PushPressError.sessionChanged }
        let result: ReservationData = try await graphQL("CreateReservation", variables: [
            "clientUserUuid": session.clientUserUUID, "calendarItemUuid": classID,
            "subscriptionUuid": subscriptionID, "source": "member_app_ios",
        ], token: session.accessToken, mutation: true)
        return result.createReservation
    }

    /// Read-only: verifies ownership, exact class, state and the gym's early-cancellation window.
    public func prepareCancellation(reservationID: String, classID: String) async throws -> CancellationPreview {
        try Self.validateID(reservationID)
        try Self.validateID(classID)
        let session = try requireSession()
        let before = generation
        let reservations = try await upcomingReservations()
        let matches = reservations.filter { $0.uuid == reservationID }
        guard matches.count == 1, let reservation = matches.first,
              reservation.calendarItemUuid == classID,
              reservation.user == session.userUUID, reservation.clientUuid == session.clientUUID,
              reservation.clientUserUuid == nil || reservation.clientUserUuid == session.clientUserUUID,
              reservation.rawStatus == "reserved", reservation.isActive == true,
              reservation.isCancelled == false, reservation.waitlisted == false,
              reservation.lateCancel == false else {
            throw PushPressError.invalidInput("The exact active, confirmed reservation for this member and class could not be verified. Nothing was cancelled.")
        }
        let details = try await classDetails(id: classID, session: session)
        guard details.uuid == classID, details.rawStartTime == reservation.rawStartTime else {
            throw PushPressError.invalidResponse("reservation and class occurrence disagree")
        }
        let gym: Gym = try await get("/v2/client/client/\(session.clientUUID)", token: session.accessToken)
        guard gym.uuid == session.clientUUID else { throw PushPressError.invalidResponse("gym identity mismatch") }
        let times = try CancellationPolicy.times(rawStart: details.rawStartTime, timezone: gym.timezone,
                                                offsetMinutes: details.registrationLateCancelOffset)
        try CancellationPolicy.requireEarly(cutoff: times.cutoff, now: Date())
        guard generation == before else { throw PushPressError.sessionChanged }
        return CancellationPreview(reservationID: reservationID, classID: classID, title: details.title,
                                   gymTimezone: gym.timezone, classStart: times.start,
                                   lateCancellationBegins: times.cutoff, subscriptionID: reservation.subscription)
    }

    /// Revalidates all preview checks. Supports early cancellation only; never retries a mutation.
    public func cancelReservation(reservationID: String, classID: String) async throws -> CancellationResult {
        guard cancellationAttempts.insert(reservationID).inserted else {
            throw PushPressError.invalidInput("Cancellation was already attempted by this client. Reconcile reservations; do not blindly retry.")
        }
        let before = generation
        let preview = try await prepareCancellation(reservationID: reservationID, classID: classID)
        let session = try requireSession()
        guard generation == before else { throw PushPressError.sessionChanged }
        try CancellationPolicy.requireEarly(cutoff: preview.lateCancellationBegins, now: Date())
        let result: CancelReservationData = try await graphQL("CancelReservation", variables: [
            "reservationId": reservationID,
        ], token: session.accessToken, mutation: true)
        guard result.cancelReservation.uuid == reservationID else {
            throw PushPressError.mutationOutcomeUnknown("CancelReservation")
        }
        // Acknowledgment alone is insufficient: reconcile independently, without repeating the write.
        do {
            guard generation == before else { throw PushPressError.sessionChanged }
            let remaining = try await upcomingReservations().filter { $0.uuid == reservationID }
            guard generation == before else { throw PushPressError.sessionChanged }
            guard remaining.isEmpty || (remaining.count == 1 && remaining[0].isCancelled == true &&
                                        remaining[0].isActive == false && remaining[0].calendarItemUuid == classID) else {
                throw PushPressError.mutationOutcomeUnknown("CancelReservation")
            }
        } catch { throw PushPressError.mutationOutcomeUnknown("CancelReservation") }
        return CancellationResult(reservationID: reservationID, classID: classID, status: "cancelled")
    }

    public func billingMethods() async throws -> [BillingMethod] {
        try await billingMethods(for: requireSession())
    }

    public func plan(id: String) async throws -> PurchasePlan {
        let page = try await bootstrap(planID: id)
        guard let plan = page.plan, plan.planUuid == id, plan.active else { throw PushPressError.planUnavailable }
        if let session, plan.clientUuid != session.clientUUID { throw PushPressError.planUnavailable }
        return plan
    }

    public func prepareTenClassPassPurchase(planID: String, billingID: String,
                                           priceID: String? = nil) async throws -> PurchaseQuote {
        let session = try requireSession()
        let before = generation
        let plan = try await plan(id: planID)
        guard plan.clientUuid == session.clientUUID, plan.type == "session-pack", plan.limitCheckinsQuantity == 10 else {
            throw PushPressError.invalidInput("The selected plan is not a ten-session pack for this gym.")
        }
        let price: PlanPrice
        if let priceID, let match = plan.prices.first(where: { $0.planPriceUuid == priceID }) {
            price = match
        } else if priceID == nil, plan.prices.count == 1, let only = plan.prices.first {
            price = only
        } else {
            throw PushPressError.invalidInput("Select a valid price ID; a plan with multiple prices cannot be chosen implicitly.")
        }
        guard price.interval == 0, !price.recursForever, price.occurrences == 1 else {
            throw PushPressError.invalidInput("Only a nonrecurring ten-session purchase is supported.")
        }
        let methods = try await billingMethods(for: session)
        guard let billing = methods.first(where: { $0.uuid == billingID && $0.isActive && !$0.isDeleted }) else {
            throw PushPressError.invalidInput("Select an active saved billing method belonging to this user.")
        }
        let invoice = try await invoicePreview(plan: plan, price: price, session: session)
        guard generation == before else { throw PushPressError.sessionChanged }
        let quote = PurchaseQuote(id: UUID(), plan: plan, price: price, billing: billing, invoice: invoice, createdAt: Date())
        quotes[quote.id] = quote
        return quote
    }

    public func purchase(_ quote: PurchaseQuote, authorization: PurchaseAuthorization) async throws -> PurchaseOutcome {
        let session = try requireSession()
        let before = generation
        guard let original = quotes[quote.id], Date().timeIntervalSince(original.createdAt) < 300 else {
            throw PushPressError.staleQuote
        }
        guard authorization.maximumTotal >= 0, original.invoice.total >= 0,
              original.invoice.total <= authorization.maximumTotal,
              original.invoice.currency.uppercased() == authorization.currency else {
            throw PushPressError.spendingLimitExceeded
        }
        let latest = try await invoicePreview(plan: original.plan, price: original.price, session: session)
        guard generation == before else { throw PushPressError.sessionChanged }
        guard latest.total == original.invoice.total, latest.currency == original.invoice.currency else {
            quotes.removeValue(forKey: original.id)
            throw PushPressError.quoteChanged
        }
        // Consume before the write, including unknown outcomes, so concurrent callers cannot spend the same quote twice.
        guard quotes.removeValue(forKey: original.id) != nil,
              Date().timeIntervalSince(original.createdAt) < 300 else { throw PushPressError.staleQuote }
        let data = try await send(path: "/v2/subscription/\(session.clientUUID)/subscription/purchase", method: "POST", body: [
            "userUuid": session.userUUID, "billing": original.billing.uuid,
            "planUuid": original.plan.planUuid, "planPriceUuid": original.price.planPriceUuid,
            "subscriptionStart": NSNull(), "onSession": true, "calendarItemId": NSNull(),
            "discount": NSNull(), "acknowledgeDuplicatePlan": authorization.acknowledgeDuplicatePlan,
        ], token: session.accessToken, mutation: "purchase")
        do {
            let tag = try JSONDecoder().decode(PurchaseTag.self, from: data).tag
            switch tag {
            case "SubscriptionPurchaseRequiresDuplicateConfirm":
                let duplicate = try JSONDecoder().decode(DuplicatePlan.self, from: data)
                if before == generation { quotes[original.id] = original }
                return .requiresDuplicateConfirmation(duplicate)
            case "SubscriptionPurchaseResult":
                return .purchased(try JSONDecoder().decode(PurchasedSubscription.self, from: data))
            default: throw PushPressError.mutationOutcomeUnknown("purchase")
            }
        } catch {
            throw PushPressError.mutationOutcomeUnknown("purchase")
        }
    }

    private func requireSession() throws -> Session {
        guard let session else { throw PushPressError.notAuthenticated }
        if let expiry = session.expiresAt, expiry <= Date() { throw PushPressError.sessionExpired }
        return session
    }

    private func subscriptions(for session: Session) async throws -> [Subscription] {
        let data: SubscriptionsData = try await graphQL("GetUserSubscriptions", variables: ["userUuid": session.userUUID], token: session.accessToken)
        return data.paginatedResponse.subscriptions
    }

    private func classDetails(id: String, session: Session) async throws -> ClassDetails {
        try Self.validateID(id)
        let data: ClassData = try await graphQL("GetClass", variables: ["classId": id], token: session.accessToken)
        return data.getClass
    }

    private func billingMethods(for session: Session) async throws -> [BillingMethod] {
        var result: [BillingMethod] = []
        for page in 1...100 {
            var query = [URLQueryItem(name: "user_uuid", value: session.userUUID)]
            if page > 1 { query.append(.init(name: "page", value: String(page))) }
            let data: Page<BillingMethod> = try await get("/v2/billing/billing", query: query, token: session.accessToken)
            guard data.page == page else { throw PushPressError.invalidResponse("billing pagination did not advance") }
            result += data.data
            if !data.hasMore { return result }
        }
        throw PushPressError.invalidResponse("billing exceeded 100 pages")
    }

    private func invoicePreview(plan: PurchasePlan, price: PlanPrice, session: Session) async throws -> InvoicePreview {
        let data = try await send(path: "/v2/billing/invoice/preview", method: "POST", body: [
            "clientUuid": session.clientUUID, "products": [["type": "PLAN", "productUuid": plan.planUuid, "planPriceUuid": price.planPriceUuid]],
        ], token: session.accessToken)
        let result = try decode(PreviewEnvelope.self, from: data)
        guard result.success, result.status == 200, result.data.total >= 0 else {
            throw PushPressError.invalidResponse("invoice preview was unsuccessful")
        }
        return result.data
    }

    private func bootstrap(planID: String? = nil) async throws -> PageProps {
        if let planID { try Self.validateID(planID) }
        let path = "/landing/plans" + (planID.map { "/\($0)" } ?? "")
        let data = try await send(path: path, origin: gymURL)
        guard let html = String(data: data, encoding: .utf8) else { throw PushPressError.invalidResponse("page is not UTF-8") }
        let regex = try NSRegularExpression(pattern: #"<script\b[^>]*\bid\s*=\s*["']__NEXT_DATA__["'][^>]*>(.*?)</script\s*>"#,
                                            options: [.caseInsensitive, .dotMatchesLineSeparators])
        guard let match = regex.firstMatch(in: html, range: NSRange(html.startIndex..., in: html)),
              let range = Range(match.range(at: 1), in: html) else {
            throw PushPressError.invalidResponse("page has no Next.js bootstrap data")
        }
        return try decode(NextData.self, from: Data(html[range].utf8)).props.pageProps
    }

    private func get<T: Decodable & Sendable>(_ path: String, query: [URLQueryItem] = [], token: String) async throws -> T {
        try decode(T.self, from: await send(path: path, query: query, token: token))
    }

    private func graphQL<T: Decodable & Sendable>(_ operation: String, variables: [String: Any], token: String,
                                                 mutation: Bool = false) async throws -> T {
        guard let url = Bundle.module.url(forResource: operation, withExtension: "graphql", subdirectory: "Queries") else {
            throw PushPressError.invalidResponse("missing bundled GraphQL document")
        }
        let query = try String(contentsOf: url, encoding: .utf8)
        let raw = try await send(path: "/v2/graph/graphql", method: "POST", body: [
            "operationName": operation, "query": query, "variables": variables,
        ], token: token, mutation: mutation ? operation : nil)
        do {
            let result = try JSONDecoder().decode(GraphQLResponse<T>.self, from: raw)
            if let errors = result.errors, !errors.isEmpty { throw PushPressError.graphQL(errors) }
            guard let data = result.data else { throw PushPressError.invalidResponse("GraphQL data is missing") }
            return data
        } catch let error as PushPressError {
            if case .graphQL = error { throw error }
            if mutation { throw PushPressError.mutationOutcomeUnknown(operation) }
            throw error
        } catch {
            if mutation { throw PushPressError.mutationOutcomeUnknown(operation) }
            throw PushPressError.invalidResponse("GraphQL JSON shape changed")
        }
    }

    private func send(path: String, origin: URL? = nil, method: String = "GET", query: [URLQueryItem] = [],
                      body: [String: Any]? = nil, token: String? = nil, mutation: String? = nil) async throws -> Data {
        var components = URLComponents(url: origin ?? apiURL, resolvingAgainstBaseURL: false)!
        components.path = path
        components.queryItems = query.isEmpty ? nil : query
        guard let url = components.url else { throw PushPressError.invalidInput("Invalid request URL.") }
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("PushPressSwift/0.1", forHTTPHeaderField: "User-Agent")
        request.setValue(origin == nil ? "application/json" : "text/html", forHTTPHeaderField: "Accept")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        if let body {
            request.httpBody = try JSONSerialization.data(withJSONObject: body, options: [.sortedKeys])
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        let response: HTTPResponse
        do { response = try await transport.send(request) }
        catch {
            if let mutation { throw PushPressError.mutationOutcomeUnknown(mutation) }
            throw error
        }
        guard (200..<300).contains(response.status) else {
            if let mutation, response.status >= 500 { throw PushPressError.mutationOutcomeUnknown(mutation) }
            throw PushPressError.httpStatus(response.status)
        }
        return response.data
    }

    private func decode<T: Decodable>(_ type: T.Type, from data: Data) throws -> T {
        do { return try JSONDecoder().decode(type, from: data) }
        catch { throw PushPressError.invalidResponse("JSON shape changed") }
    }

    private static func validateID(_ id: String) throws {
        guard !id.isEmpty, id.range(of: #"^[A-Za-z0-9_.-]+$"#, options: .regularExpression) != nil else {
            throw PushPressError.invalidInput("An identifier may contain only letters, numbers, dots, hyphens, and underscores.")
        }
    }

    private static func validateDate(_ value: String) throws {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.isLenient = false
        guard let date = formatter.date(from: value), formatter.string(from: date) == value else {
            throw PushPressError.invalidInput("Use a valid calendar date in YYYY-MM-DD format.")
        }
    }

    private static func expiration(of jwt: String) -> Date? {
        let pieces = jwt.split(separator: ".")
        guard pieces.count == 3 else { return nil }
        var body = String(pieces[1]).replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        body += String(repeating: "=", count: (4 - body.count % 4) % 4)
        guard let data = Data(base64Encoded: body), let claims = try? JSONDecoder().decode(Expiry.self, from: data) else { return nil }
        return Date(timeIntervalSince1970: claims.exp)
    }
}

private struct Expiry: Decodable { let exp: TimeInterval }
private struct GraphQLResponse<T: Decodable>: Decodable { let data: T?; let errors: [GraphQLIssue]? }
private struct LoginData: Decodable, Sendable {
    struct Auth: Decodable, Sendable { let accessToken: String; let refreshToken: String?; let clientUserUuid: String }
    let login: Auth
}
private struct ProfileData: Decodable, Sendable {
    struct Profile: Decodable, Sendable { let userUuid: String }
    let getLoggedInProfile: Profile
}
private struct SubscriptionsData: Decodable, Sendable {
    struct Subscriptions: Decodable, Sendable { let subscriptions: [Subscription] }
    let paginatedResponse: Subscriptions
}
private struct ClassData: Decodable, Sendable { let getClass: ClassDetails }
private struct ReservationsData: Decodable, Sendable { let reservations: [Reservation] }
private struct ReservationData: Decodable, Sendable { let createReservation: Reservation }
private struct Page<T: Decodable & Sendable>: Decodable, Sendable { let page: Int; let hasMore: Bool; let data: [T] }
private struct CalendarEnvelope: Decodable, Sendable { let data: Page<CalendarItem> }
private struct PreviewEnvelope: Decodable { let success: Bool; let status: Int; let data: InvoicePreview }
private struct PurchaseTag: Decodable { let tag: String }
private struct NextData: Decodable {
    struct Props: Decodable { let pageProps: PageProps }
    let props: Props
}
private struct PageProps: Decodable, Sendable { let client: Gym; let publicToken: String?; let plan: PurchasePlan? }

private struct CancelReservationData: Decodable, Sendable {
    struct Receipt: Decodable, Sendable { let uuid: String }
    let cancelReservation: Receipt
}
