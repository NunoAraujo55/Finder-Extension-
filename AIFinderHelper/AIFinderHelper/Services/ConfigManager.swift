import Foundation
import Security
import Combine

final class ConfigManager: ObservableObject {
    static let shared = ConfigManager()

    @Published var selectedModel: ClaudeModel {
        didSet {
            UserDefaults.shared.set(selectedModel.rawValue, forKey: "selectedModel")
        }
    }

    @Published var usageStats: UsageStats {
        didSet {
            saveUsageStats()
        }
    }

    @Published var hasAPIKey: Bool = false

    private init() {
        let modelRaw = UserDefaults.shared.string(forKey: "selectedModel") ?? AppConfig.defaultModel.rawValue
        self.selectedModel = ClaudeModel(rawValue: modelRaw) ?? .haiku
        self.usageStats = Self.loadUsageStats()
        self.hasAPIKey = getAPIKey() != nil
    }

    // MARK: - API Key (Keychain)

    func setAPIKey(_ key: String) -> Bool {
        deleteAPIKey()

        let data = key.data(using: .utf8)!
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConfig.keychainService,
            kSecAttrAccount as String: AppConfig.keychainAccount,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        hasAPIKey = status == errSecSuccess
        return status == errSecSuccess
    }

    func getAPIKey() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConfig.keychainService,
            kSecAttrAccount as String: AppConfig.keychainAccount,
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
    func deleteAPIKey() -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConfig.keychainService,
            kSecAttrAccount as String: AppConfig.keychainAccount,
        ]

        let status = SecItemDelete(query as CFDictionary)
        if status == errSecSuccess || status == errSecItemNotFound {
            hasAPIKey = false
            return true
        }
        return false
    }

    // MARK: - Usage Stats

    func recordResult(_ result: ProcessingResult) {
        usageStats.add(result)
    }

    private func saveUsageStats() {
        guard let data = try? JSONEncoder().encode(usageStats) else { return }
        UserDefaults.shared.set(data, forKey: "usageStats")
    }

    private static func loadUsageStats() -> UsageStats {
        guard let data = UserDefaults.shared.data(forKey: "usageStats"),
              let stats = try? JSONDecoder().decode(UsageStats.self, from: data) else {
            return UsageStats()
        }
        return stats
    }
}

// MARK: - Shared UserDefaults

extension UserDefaults {
    static var shared: UserDefaults {
        UserDefaults(suiteName: AppConfig.appGroupID) ?? .standard
    }
}
