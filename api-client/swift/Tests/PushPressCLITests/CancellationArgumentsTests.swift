import Testing
@testable import PushPressCLI

@Test func cancellationRequiresExactSelectionBeforeLoadingKeychain() throws {
    for arguments in [["cancel"], ["cancel", "--reservation", "res_example"],
                      ["cancel", "--class", "cal_example"],
                      ["cancel", "--reservation", "../wrong", "--class", "cal_example"],
                      ["cancel", "--reservation", "res_example", "--class", "cal_example", "--force"]] {
        #expect(throws: CLIError.self) { try Arguments(arguments) }
    }
    let preview = try Arguments(["cancel", "--reservation", "res_example", "--class", "cal_example", "--profile", "test"])
    #expect(!preview.has("confirm"))
    let confirmed = try Arguments(["cancel", "--reservation", "res_example", "--class", "cal_example", "--confirm"])
    #expect(confirmed.has("confirm"))
    #expect(try Arguments(["cancel", "--help"]).has("help"))
}
