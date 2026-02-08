import Foundation
import Combine

/// Manages model selection preferences (SRP: only model/provider state).
/// API key management is delegated to KeychainManager (APIKeyManaging).
/// Usage stats are delegated to UsageRepository (UsageTracking).
final class ConfigManager: ObservableObject {
    static let shared = ConfigManager()

    // MARK: - Dependencies (DIP)

    let keychain: APIKeyManaging
    let usage: UsageRepository

    // MARK: - Published Properties

    @Published var selectedModel: AIModel {
        didSet {
            UserDefaults.shared.set(selectedModel.rawValue, forKey: "selectedAIModel")
        }
    }

    /// The provider is derived from the selected model
    var selectedProvider: AIProvider {
        selectedModel.provider
    }

    /// Does the currently selected model's provider have an API key?
    var hasAPIKey: Bool {
        keychain.hasAPIKey(for: selectedProvider)
    }

    /// Returns the display name for the currently selected model
    var currentModelDisplayName: String {
        selectedModel.displayName
    }

    // MARK: - Init

    private convenience init() {
        self.init(
            keychain: KeychainManager.shared,
            usage: UsageRepository.shared
        )
    }

    init(keychain: APIKeyManaging, usage: UsageRepository) {
        self.keychain = keychain
        self.usage = usage

        let modelRaw = UserDefaults.shared.string(forKey: "selectedAIModel") ?? AppConfig.defaultModel.rawValue
        self.selectedModel = AIModel(rawValue: modelRaw) ?? .claudeHaiku
    }
}

// MARK: - Shared UserDefaults

extension UserDefaults {
    static var shared: UserDefaults {
        UserDefaults(suiteName: AppConfig.appGroupID) ?? .standard
    }
}
