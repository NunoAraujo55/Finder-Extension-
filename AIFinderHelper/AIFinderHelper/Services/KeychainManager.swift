import Foundation
import Security

// MARK: - Protocol (ISP)

/// Focused protocol for API key management
protocol APIKeyManaging {
    func getAPIKey(for provider: AIProvider) -> String?
    func setAPIKey(_ key: String, for provider: AIProvider) -> Bool
    @discardableResult func deleteAPIKey(for provider: AIProvider) -> Bool
    func hasAPIKey(for provider: AIProvider) -> Bool
}

// MARK: - Implementation (SRP: only Keychain operations)

final class KeychainManager: APIKeyManaging {
    static let shared = KeychainManager()

    private init() {}

    func getAPIKey(for provider: AIProvider) -> String? {
        let (service, account) = keychainIdentifiers(for: provider)
        return readKeychain(service: service, account: account)
    }

    func setAPIKey(_ key: String, for provider: AIProvider) -> Bool {
        let (service, account) = keychainIdentifiers(for: provider)
        deleteKeychain(service: service, account: account)

        guard let data = key.data(using: .utf8) else { return false }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]

        return SecItemAdd(query as CFDictionary, nil) == errSecSuccess
    }

    @discardableResult
    func deleteAPIKey(for provider: AIProvider) -> Bool {
        let (service, account) = keychainIdentifiers(for: provider)
        return deleteKeychain(service: service, account: account)
    }

    func hasAPIKey(for provider: AIProvider) -> Bool {
        getAPIKey(for: provider) != nil
    }

    // MARK: - Private Keychain Helpers

    private func keychainIdentifiers(for provider: AIProvider) -> (service: String, account: String) {
        switch provider {
        case .claude:
            return (AppConfig.keychainService, AppConfig.keychainAccount)
        case .gemini:
            return (AppConfig.geminiKeychainService, AppConfig.geminiKeychainAccount)
        }
    }

    private func readKeychain(service: String, account: String) -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne,
        ]

        var result: AnyObject?
        let status = SecItemCopyMatching(query as CFDictionary, &result)

        guard status == errSecSuccess, let data = result as? Data else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

    @discardableResult
    private func deleteKeychain(service: String, account: String) -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
        ]

        let status = SecItemDelete(query as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}
