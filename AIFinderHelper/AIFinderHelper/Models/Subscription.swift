import Foundation

// MARK: - Subscription Tier

enum SubscriptionTier: String, CaseIterable, Identifiable, Codable {
    case free
    case pro

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .free: return "Free"
        case .pro: return "Pro"
        }
    }

    var price: String {
        switch self {
        case .free: return "Free"
        case .pro: return "$4.99/month"
        }
    }

    var tierDescription: String {
        switch self {
        case .free: return "Bring your own API key. All core AI features."
        case .pro: return "Premium UI: outline sidebar, export, custom prompts, batch processing, conversation history."
        }
    }
}

// MARK: - Pro Features

enum ProFeature: String, CaseIterable, Identifiable {
    case outlineSidebar
    case exportSave
    case customPrompts
    case batchProcessing
    case conversationHistory

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .outlineSidebar: return "Outline Sidebar"
        case .exportSave: return "Export & Save Results"
        case .customPrompts: return "Custom Prompts"
        case .batchProcessing: return "Batch File Processing"
        case .conversationHistory: return "Conversation History"
        }
    }

    var icon: String {
        switch self {
        case .outlineSidebar: return "list.bullet.indent"
        case .exportSave: return "square.and.arrow.down"
        case .customPrompts: return "text.cursor"
        case .batchProcessing: return "doc.on.doc"
        case .conversationHistory: return "clock.arrow.circlepath"
        }
    }
}

// MARK: - Managed Key Model Eligibility

extension AIModel {
    /// Models available when using the managed API key (cheap models only)
    static var managedKeyModels: [AIModel] {
        [.claudeHaiku, .geminiFlash]
    }

    var isManagedKeyEligible: Bool {
        AIModel.managedKeyModels.contains(self)
    }
}
