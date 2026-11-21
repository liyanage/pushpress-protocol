import Foundation
import PushPress
import Security

struct SessionVault {
    private let service = "PushPressCLI.session.v1"

    func load(profile: String) throws -> Session {
        var query = baseQuery(profile)
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var result: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &result)
        if status == errSecItemNotFound { throw PushPressError.notAuthenticated }
        try check(status)
        guard let data = result as? Data else { throw CLIError("Invalid Keychain session data.") }
        return try JSONDecoder().decode(Session.self, from: data)
    }

    func save(_ session: Session, profile: String) throws {
        let data = try JSONEncoder().encode(session)
        let query = baseQuery(profile)
        let status = SecItemUpdate(query as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if status == errSecItemNotFound {
            var item = query
            item[kSecValueData as String] = data
            item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
            try check(SecItemAdd(item as CFDictionary, nil))
        } else {
            try check(status)
        }
    }

    func delete(profile: String) throws {
        let status = SecItemDelete(baseQuery(profile) as CFDictionary)
        if status != errSecItemNotFound { try check(status) }
    }

    private func baseQuery(_ profile: String) -> [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: service, kSecAttrAccount as String: profile]
    }

    private func check(_ status: OSStatus) throws {
        guard status == errSecSuccess else { throw CLIError("Keychain operation failed (OSStatus \(status)).") }
    }
}
