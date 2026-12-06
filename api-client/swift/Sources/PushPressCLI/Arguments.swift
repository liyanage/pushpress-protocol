import Foundation

struct CLIError: Error, LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

struct Arguments {
    let command: String
    private var values: [String: String] = [:]
    private var flags: Set<String> = []

    init(_ arguments: [String]) throws {
        if arguments.isEmpty || arguments == ["--help"] || arguments == ["help"] {
            command = "help"
            return
        }
        command = arguments[0]
        let definitions: [String: (values: Set<String>, flags: Set<String>)] = [
            "login": (["gym", "email"], ["password-stdin"]),
            "logout": ([], []), "credits": ([], ["all"]), "billing": ([], []),
            "classes": (["date", "title"], []), "class": (["id"], []),
            "reservations": ([], []), "plan": (["plan", "plan-label"], []),
            "plan-save": (["gym", "label", "plan"], []),
            "purchase-10": (["plan", "plan-label", "price", "billing", "max-total", "currency"], ["confirm", "acknowledge-duplicate"]),
            "cancel": (["reservation", "class"], ["confirm"]),
            "book": (["class", "subscription"], ["confirm"]),
        ]
        guard let definition = definitions[command] else { throw CLIError("Unknown command: \(command). Use pushpress help.") }
        let valueNames = definition.values.union(["profile"])
        let flagNames = definition.flags.union(["json", "help"])
        var index = 1
        while index < arguments.count {
            let argument = arguments[index]
            guard argument.hasPrefix("--") else { throw CLIError("Unexpected argument: \(argument).") }
            let name = String(argument.dropFirst(2))
            guard values[name] == nil, !flags.contains(name) else { throw CLIError("Duplicate option --\(name).") }
            if flagNames.contains(name) {
                flags.insert(name)
            } else if valueNames.contains(name) {
                index += 1
                guard index < arguments.count, !arguments[index].hasPrefix("--") else { throw CLIError("--\(name) requires a value.") }
                values[name] = arguments[index]
            } else {
                throw CLIError("Unknown option --\(name) for \(command).")
            }
            index += 1
        }
        if !has("help") {
            if command == "cancel" {
                for name in ["reservation", "class"] {
                    let id = try require(name)
                    guard id.range(of: #"^[A-Za-z0-9_.-]+$"#, options: .regularExpression) != nil else {
                        throw CLIError("--\(name) must be an exact identifier.")
                    }
                }
            }
            if command == "plan" || command == "purchase-10" {
                guard !(value("plan") != nil && value("plan-label") != nil) else {
                    throw CLIError("Use either --plan or --plan-label, not both.")
                }
                guard value("plan") != nil || value("plan-label") != nil else {
                    throw CLIError("Specify --plan-label LABEL or --plan PLAN_ID; there is no default plan.")
                }
            }
            if let id = value("plan") { try PlanStore.validatePlanID(id) }
            if let label = value("plan-label") ?? value("label") { try PlanStore.validateLabel(label) }
        }
        guard profile.range(of: #"^[A-Za-z0-9_.-]{1,64}$"#, options: .regularExpression) != nil else {
            throw CLIError("Profile names must be 1–64 letters, numbers, dots, underscores, or hyphens.")
        }
    }

    func resolvePlan(gymURL: URL, store: PlanStore) throws -> String {
        if let id = value("plan") { return id }
        return try store.resolve(label: require("plan-label"), gym: gymURL.absoluteString, profile: profile)
    }

    var profile: String { values["profile"] ?? "default" }
    var json: Bool { has("json") }
    func has(_ name: String) -> Bool { flags.contains(name) }
    func value(_ name: String) -> String? { values[name] }
    func require(_ name: String) throws -> String {
        guard let value = values[name], !value.isEmpty else { throw CLIError("--\(name) is required.") }
        return value
    }
}
