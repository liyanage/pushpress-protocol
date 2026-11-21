import Foundation
import Testing
@testable import PushPressCLI

private func withStore(_ body: (PlanStore) throws -> Void) throws {
    let directory = FileManager.default.temporaryDirectory.appendingPathComponent("pushpress-tests-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: directory) }
    try body(PlanStore(directory: directory))
}

@Test func labelsPersistAndAreScopedByGymAndProfile() throws {
    try withStore { store in
        try store.save(planID: "plan_synthetic_one", label: "ten", gym: "example-gym", profile: "test")
        try store.save(planID: "plan_synthetic_two", label: "ten", gym: "other-gym", profile: "test")
        try store.save(planID: "plan_synthetic_three", label: "ten", gym: "example-gym", profile: "other")
        let reopened = try PlanStore(directory: store.directory)
        #expect(try reopened.resolve(label: "ten", gym: "https://EXAMPLE-GYM.pushpress.com/", profile: "test") == "plan_synthetic_one")
        #expect(try reopened.resolve(label: "ten", gym: "other-gym", profile: "test") == "plan_synthetic_two")
        #expect(try reopened.resolve(label: "ten", gym: "example-gym", profile: "other") == "plan_synthetic_three")
        #expect(throws: CLIError.self) { try reopened.resolve(label: "ten", gym: "example-gym", profile: "missing") }
        #expect(throws: CLIError.self) { try reopened.resolve(label: "Ten", gym: "example-gym", profile: "test") }
        try reopened.save(planID: "plan_synthetic_replacement", label: "ten", gym: "example-gym", profile: "test")
        #expect(try store.resolve(label: "ten", gym: "example-gym", profile: "test") == "plan_synthetic_replacement")
        #expect(try store.resolve(label: "ten", gym: "other-gym", profile: "test") == "plan_synthetic_two")
        let attributes = try FileManager.default.attributesOfItem(atPath: store.file.path)
        #expect((attributes[.posixPermissions] as? NSNumber)?.intValue == 0o600)
    }
}

@Test func selectionRequiresExactlyOnePlanSource() throws {
    for command in ["plan", "purchase-10"] {
        #expect(throws: CLIError.self) { try Arguments([command]) }
        #expect(throws: CLIError.self) { try Arguments([command, "--plan", "plan_synthetic", "--plan-label", "ten"]) }
        #expect(throws: CLIError.self) { try Arguments([command, "--plan-label", ""]) }
        #expect(throws: CLIError.self) { try Arguments([command, "--plan-label", "ten", "--plan-label", "ten"]) }
        #expect(try Arguments([command, "--help"]).has("help"))
        try withStore { store in
            let gym = URL(string: "https://example-gym.pushpress.com")!
            let raw = try Arguments([command, "--plan", "plan_synthetic"])
            #expect(try raw.resolvePlan(gymURL: gym, store: store) == "plan_synthetic")
            let alias = try Arguments([command, "--plan-label", "ten", "--profile", "test"])
            #expect(throws: CLIError.self) { try alias.resolvePlan(gymURL: gym, store: store) }
            #expect(!FileManager.default.fileExists(atPath: store.directory.path))
            try store.save(planID: "plan_synthetic", label: "ten", gym: "example-gym", profile: "test")
            #expect(try alias.resolvePlan(gymURL: gym, store: store) == "plan_synthetic")
        }
    }
}

@Test func invalidRegistrationDoesNotCreateConfiguration() throws {
    try withStore { store in
        for gym in ["https://example.invalid", "http://example-gym.pushpress.com", "https://example-gym.pushpress.com/path", "https://api.pushpress.com", "https://example-gym.pushpress.com?x=y"] {
            #expect(throws: CLIError.self) { try store.save(planID: "plan_synthetic", label: "ten", gym: gym, profile: "test") }
        }
        #expect(throws: CLIError.self) { try store.save(planID: "bad/id", label: "ten", gym: "example-gym", profile: "test") }
        #expect(throws: CLIError.self) { try store.save(planID: "plan_synthetic", label: "two words", gym: "example-gym", profile: "test") }
        #expect(throws: CLIError.self) { try store.save(planID: "plan_synthetic", label: "ten", gym: "example-gym", profile: "") }
        #expect(!FileManager.default.fileExists(atPath: store.directory.path))
    }
}

@Test func corruptOrFutureConfigIsNotOverwritten() throws {
    try withStore { store in
        try FileManager.default.createDirectory(at: store.directory, withIntermediateDirectories: true)
        for text in ["not-json", #"{"version":2,"gyms":{}}"#] {
            let original = Data(text.utf8)
            try original.write(to: store.file)
            #expect(throws: CLIError.self) { try store.save(planID: "plan_synthetic", label: "ten", gym: "example-gym", profile: "test") }
            #expect(try Data(contentsOf: store.file) == original)
        }
    }
}

@Test func configLocationMustBeOutsideCheckout() throws {
    #expect(throws: CLIError.self) { try PlanStore(environment: ["PUSHPRESS_CONFIG_DIR": "relative/path"]) }
    let root = FileManager.default.temporaryDirectory.appendingPathComponent("pushpress-location-\(UUID().uuidString)")
    defer { try? FileManager.default.removeItem(at: root) }
    try FileManager.default.createDirectory(at: root.appendingPathComponent(".git"), withIntermediateDirectories: true)
    #expect(throws: CLIError.self) { try PlanStore(directory: root.appendingPathComponent("config")) }
}

@Test func existingReadAndLoginArgumentsStillParse() throws {
    #expect(try Arguments(["login", "--gym", "example-gym", "--email", "synthetic@example.invalid", "--profile", "test"]).command == "login")
    #expect(try Arguments(["credits", "--all", "--json", "--profile", "test"]).json)
    #expect(try Arguments(["classes", "--date", "2026-11-23"]).value("date") == "2026-11-23")
    #expect(try Arguments(["book", "--class", "class_synthetic", "--subscription", "sub_synthetic", "--confirm"]).has("confirm"))
    let purchase = try Arguments(["purchase-10", "--plan-label", "ten", "--billing", "billing_synthetic", "--confirm", "--max-total", "100", "--currency", "USD", "--acknowledge-duplicate"])
    #expect(purchase.has("confirm") && purchase.has("acknowledge-duplicate"))
    let registration = try Arguments(["plan-save", "--gym", "example-gym", "--label", "ten", "--plan", "plan_synthetic", "--profile", "test"])
    #expect(registration.command == "plan-save" && registration.profile == "test")
}
