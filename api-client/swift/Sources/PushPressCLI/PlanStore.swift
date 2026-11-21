import Darwin
import Foundation

/// Local plan references only. This store never opens a session or creates a transport.
struct PlanStore {
    let directory: URL
    var file: URL { directory.appendingPathComponent("plans.json") }

    private struct Configuration: Codable {
        var version = 1
        // Gym host -> profile -> case-sensitive label -> plan ID.
        var gyms: [String: [String: [String: String]]] = [:]
    }

    init(directory: URL? = nil, environment: [String: String] = ProcessInfo.processInfo.environment) throws {
        let location: URL
        if let directory {
            location = directory
        } else if let path = environment["PUSHPRESS_CONFIG_DIR"] {
            guard path.hasPrefix("/") else { throw CLIError("PUSHPRESS_CONFIG_DIR must be an absolute directory outside a Git checkout.") }
            location = URL(fileURLWithPath: path, isDirectory: true)
        } else {
            location = FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Library/Application Support/PushPressCLI", isDirectory: true)
        }
        self.directory = location.standardizedFileURL.resolvingSymlinksInPath()
        var ancestor = self.directory
        while ancestor.path != "/" {
            guard !FileManager.default.fileExists(atPath: ancestor.appendingPathComponent(".git").path) else {
                throw CLIError("Plan configuration must be outside a Git checkout.")
            }
            ancestor.deleteLastPathComponent()
        }
    }

    static func gymHost(_ gym: String) throws -> String {
        guard let url = URL(string: gym.contains("://") ? gym : "https://\(gym)" + (gym.contains(".") ? "" : ".pushpress.com")),
              url.scheme?.lowercased() == "https", let host = url.host?.lowercased(),
              host.range(of: #"^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?\.pushpress\.com$"#, options: .regularExpression) != nil,
              host != "api.pushpress.com", host != "trainapi.pushpress.com",
              url.user == nil, url.password == nil, url.port == nil,
              url.query == nil, url.fragment == nil, ["", "/"].contains(url.path) else {
            throw CLIError("Use a gym subdomain or an HTTPS gym origin, without a path, port, or query.")
        }
        return host
    }

    static func validateLabel(_ label: String) throws {
        guard label.range(of: #"^[A-Za-z0-9_.-]{1,64}$"#, options: .regularExpression) != nil else {
            throw CLIError("Plan labels must be 1–64 letters, numbers, dots, underscores, or hyphens.")
        }
    }

    static func validatePlanID(_ id: String) throws {
        guard id.range(of: #"^[A-Za-z0-9_.-]{1,256}$"#, options: .regularExpression) != nil else {
            throw CLIError("Plan IDs must be 1–256 letters, numbers, dots, underscores, or hyphens.")
        }
    }

    private static func validateProfile(_ profile: String) throws {
        guard profile.range(of: #"^[A-Za-z0-9_.-]{1,64}$"#, options: .regularExpression) != nil else {
            throw CLIError("Profile names must be 1–64 letters, numbers, dots, underscores, or hyphens.")
        }
    }

    func resolve(label: String, gym: String, profile: String) throws -> String {
        try Self.validateLabel(label)
        try Self.validateProfile(profile)
        let host = try Self.gymHost(gym)
        guard let id = try read().gyms[host]?[profile]?[label] else {
            throw CLIError("No plan label '\(label)' for gym '\(host)' and profile '\(profile)'. Register it with plan-save or use --plan PLAN_ID.")
        }
        try Self.validatePlanID(id)
        return id
    }

    func save(planID: String, label: String, gym: String, profile: String) throws {
        try Self.validatePlanID(planID)
        try Self.validateLabel(label)
        try Self.validateProfile(profile)
        let host = try Self.gymHost(gym)
        let manager = FileManager.default
        do {
            try manager.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o700])
        } catch { throw CLIError("Cannot create the plan configuration directory.") }
        // Serialize read-modify-write across CLI processes; atomic replacement keeps readers consistent.
        let lock = open(directory.appendingPathComponent(".plans.lock").path, O_CREAT | O_RDWR | O_NOFOLLOW, 0o600)
        guard lock >= 0 else { throw CLIError("Cannot open the plan configuration lock.") }
        defer { close(lock) }
        guard flock(lock, LOCK_EX) == 0 else { throw CLIError("Cannot lock the plan configuration.") }
        defer { flock(lock, LOCK_UN) }
        var config = try read()
        config.gyms[host, default: [:]][profile, default: [:]][label] = planID
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        let data = try encoder.encode(config)
        let temporary = directory.appendingPathComponent(".plans-\(UUID().uuidString).tmp")
        defer { try? manager.removeItem(at: temporary) }
        guard manager.createFile(atPath: temporary.path, contents: data, attributes: [.posixPermissions: 0o600]),
              rename(temporary.path, file.path) == 0 else {
            throw CLIError("Cannot save the plan configuration.")
        }
    }

    private func read() throws -> Configuration {
        do {
            let data = try Data(contentsOf: file)
            let config = try JSONDecoder().decode(Configuration.self, from: data)
            guard config.version == 1 else { throw CLIError("Unsupported plan configuration version; the file was not changed.") }
            return config
        } catch let error as CLIError { throw error }
        catch let error as CocoaError where error.code == .fileReadNoSuchFile { return Configuration() }
        catch { throw CLIError("Cannot read plan configuration; check plans.json permissions and JSON format. The file was not changed.") }
    }
}
