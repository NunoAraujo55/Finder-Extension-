import Foundation
import Combine

// MARK: - Protocol (ISP)

protocol SubscriptionManaging {
    var currentTier: SubscriptionTier { get }
    var isManagedKeyEnabled: Bool { get }
    var managedKeyDailyActionsRemaining: Int { get }

    func isFeatureUnlocked(_ feature: ProFeature) -> Bool
    func canPerformManagedKeyAction() -> Bool
    func recordManagedKeyAction()
    func managedAPIKey(for provider: AIProvider) -> String?
    func availableModels() -> [AIModel]
}

// MARK: - Implementation

final class SubscriptionManager: ObservableObject, SubscriptionManaging {
    static let shared = SubscriptionManager()

    // MARK: - Published State

    @Published var currentTier: SubscriptionTier {
        didSet {
            UserDefaults.shared.set(currentTier.rawValue, forKey: Keys.tier)
        }
    }

    @Published var isManagedKeyEnabled: Bool {
        didSet {
            UserDefaults.shared.set(isManagedKeyEnabled, forKey: Keys.managedKey)
            if isManagedKeyEnabled {
                ensureManagedKeyModelSelected()
            }
        }
    }

    // MARK: - Constants

    private enum Keys {
        static let tier = "subscriptionTier"
        static let managedKey = "managedKeyEnabled"
        static let managedKeyActionsDate = "managedKeyActionsDate"
        static let managedKeyActionsCount = "managedKeyActionsCount"
    }

    static let managedKeyDailyLimit = 50

    // Hardcoded managed keys (temporary — move to backend later)
    private enum ManagedKeys {
        static let claude = "sk-ant-MANAGED-KEY-PLACEHOLDER"
        static let gemini = "AIza-MANAGED-KEY-PLACEHOLDER"
    }

    // MARK: - Init

    private init() {
        let tierRaw = UserDefaults.shared.string(forKey: Keys.tier) ?? SubscriptionTier.free.rawValue
        self.currentTier = SubscriptionTier(rawValue: tierRaw) ?? .free
        self.isManagedKeyEnabled = UserDefaults.shared.bool(forKey: Keys.managedKey)
    }

    // MARK: - Tier Management (testing — replace with StoreKit later)

    func activatePro() {
        currentTier = .pro
    }

    // MARK: - Feature Gating

    func isFeatureUnlocked(_ feature: ProFeature) -> Bool {
        currentTier == .pro
    }

    // MARK: - Available Models

    func availableModels() -> [AIModel] {
        if isManagedKeyEnabled {
            return AIModel.managedKeyModels
        }
        return AIModel.allCases.map { $0 }
    }

    // MARK: - Managed Key

    func managedAPIKey(for provider: AIProvider) -> String? {
        guard isManagedKeyEnabled else { return nil }
        switch provider {
        case .claude: return ManagedKeys.claude
        case .gemini: return ManagedKeys.gemini
        }
    }

    // MARK: - Quota Enforcement

    var managedKeyDailyActionsRemaining: Int {
        let used = todayManagedKeyActions()
        return max(0, Self.managedKeyDailyLimit - used)
    }

    func canPerformManagedKeyAction() -> Bool {
        guard isManagedKeyEnabled else { return true }
        return managedKeyDailyActionsRemaining > 0
    }

    func recordManagedKeyAction() {
        guard isManagedKeyEnabled else { return }
        let today = Self.todayString()
        let storedDate = UserDefaults.shared.string(forKey: Keys.managedKeyActionsDate)

        if storedDate != today {
            UserDefaults.shared.set(today, forKey: Keys.managedKeyActionsDate)
            UserDefaults.shared.set(1, forKey: Keys.managedKeyActionsCount)
        } else {
            let current = UserDefaults.shared.integer(forKey: Keys.managedKeyActionsCount)
            UserDefaults.shared.set(current + 1, forKey: Keys.managedKeyActionsCount)
        }

        objectWillChange.send()
    }

    // MARK: - Private Helpers

    private func todayManagedKeyActions() -> Int {
        let today = Self.todayString()
        let storedDate = UserDefaults.shared.string(forKey: Keys.managedKeyActionsDate)
        guard storedDate == today else { return 0 }
        return UserDefaults.shared.integer(forKey: Keys.managedKeyActionsCount)
    }

    private static func todayString() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: Date())
    }

    private func ensureManagedKeyModelSelected() {
        let config = ConfigManager.shared
        if !config.selectedModel.isManagedKeyEligible {
            config.selectedModel = .geminiFlash
        }
    }
}
