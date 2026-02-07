import Foundation
import Security
import Combine

final class ConfigManager: ObservableObject {
    static let shared = ConfigManager()

    // MARK: - Published Properties

    @Published var selectedModel: AIModel {
        didSet {
            UserDefaults.shared.set(selectedModel.rawValue, forKey: "selectedAIModel")
        }
    }

    @Published var usageStats: UsageStats {
        didSet {
            saveUsageStats()
        }
    }

    @Published var hasClaudeAPIKey: Bool = false
    @Published var hasGeminiAPIKey: Bool = false

    /// The provider is derived from the selected model
    var selectedProvider: AIProvider {
        selectedModel.provider
    }

    /// Does the currently selected model's provider have an API key?
    var hasAPIKey: Bool {
        switch selectedProvider {
        case .claude: return hasClaudeAPIKey
        case .gemini: return hasGeminiAPIKey
        }
    }

    /// Returns the raw model string for the currently selected model
    var currentModelID: String {
        selectedModel.modelID
    }

    /// Returns the display name for the currently selected model
    var currentModelDisplayName: String {
        selectedModel.displayName
    }

    // MARK: - Init

    private init() {
        let modelRaw = UserDefaults.shared.string(forKey: "selectedAIModel") ?? AppConfig.defaultModel.rawValue
        self.selectedModel = AIModel(rawValue: modelRaw) ?? .claudeHaiku

        self.usageStats = Self.loadUsageStats()
        self.hasClaudeAPIKey = getClaudeAPIKey() != nil
        self.hasGeminiAPIKey = getGeminiAPIKey() != nil
    }

    // MARK: - Claude API Key (Keychain)

    func setClaudeAPIKey(_ key: String) -> Bool {
        deleteClaudeAPIKey()

        let data = key.data(using: .utf8)!
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConfig.keychainService,
            kSecAttrAccount as String: AppConfig.keychainAccount,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        hasClaudeAPIKey = status == errSecSuccess
        return status == errSecSuccess
    }

    func getClaudeAPIKey() -> String? {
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
    func deleteClaudeAPIKey() -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConfig.keychainService,
            kSecAttrAccount as String: AppConfig.keychainAccount,
        ]

        let status = SecItemDelete(query as CFDictionary)
        if status == errSecSuccess || status == errSecItemNotFound {
            hasClaudeAPIKey = false
            return true
        }
        return false
    }

    // MARK: - Gemini API Key (Keychain)

    func setGeminiAPIKey(_ key: String) -> Bool {
        deleteGeminiAPIKey()

        let data = key.data(using: .utf8)!
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConfig.geminiKeychainService,
            kSecAttrAccount as String: AppConfig.geminiKeychainAccount,
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock,
        ]

        let status = SecItemAdd(query as CFDictionary, nil)
        hasGeminiAPIKey = status == errSecSuccess
        return status == errSecSuccess
    }

    func getGeminiAPIKey() -> String? {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConfig.geminiKeychainService,
            kSecAttrAccount as String: AppConfig.geminiKeychainAccount,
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
    func deleteGeminiAPIKey() -> Bool {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: AppConfig.geminiKeychainService,
            kSecAttrAccount as String: AppConfig.geminiKeychainAccount,
        ]

        let status = SecItemDelete(query as CFDictionary)
        if status == errSecSuccess || status == errSecItemNotFound {
            hasGeminiAPIKey = false
            return true
        }
        return false
    }

    // MARK: - Provider-based API Key Methods

    /// Get API key for the currently selected provider
    func getAPIKey() -> String? {
        switch selectedProvider {
        case .claude: return getClaudeAPIKey()
        case .gemini: return getGeminiAPIKey()
        }
    }

    /// Set API key for a specific provider
    func setAPIKey(_ key: String, for provider: AIProvider) -> Bool {
        switch provider {
        case .claude: return setClaudeAPIKey(key)
        case .gemini: return setGeminiAPIKey(key)
        }
    }

    /// Delete API key for a specific provider
    @discardableResult
    func deleteAPIKey(for provider: AIProvider) -> Bool {
        switch provider {
        case .claude: return deleteClaudeAPIKey()
        case .gemini: return deleteGeminiAPIKey()
        }
    }

    /// Get API key for a specific provider
    func getAPIKey(for provider: AIProvider) -> String? {
        switch provider {
        case .claude: return getClaudeAPIKey()
        case .gemini: return getGeminiAPIKey()
        }
    }

    /// Does a specific provider have an API key?
    func hasAPIKey(for provider: AIProvider) -> Bool {
        switch provider {
        case .claude: return hasClaudeAPIKey
        case .gemini: return hasGeminiAPIKey
        }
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
