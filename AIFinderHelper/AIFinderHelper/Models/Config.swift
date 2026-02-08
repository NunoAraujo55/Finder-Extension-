import Foundation

// MARK: - AI Provider

enum AIProvider: String, CaseIterable, Identifiable, Codable {
    case claude
    case gemini

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .claude: return "Claude (Anthropic)"
        case .gemini: return "Gemini (Google)"
        }
    }

    var icon: String {
        switch self {
        case .claude: return "brain"
        case .gemini: return "sparkles"
        }
    }

    var keyPlaceholder: String {
        switch self {
        case .claude: return "sk-ant-..."
        case .gemini: return "AIza..."
        }
    }

    var keyHelpURL: String {
        switch self {
        case .claude: return "console.anthropic.com"
        case .gemini: return "aistudio.google.com"
        }
    }
}

// MARK: - Unified AI Model

enum AIModel: String, CaseIterable, Identifiable, Codable {
    case claudeHaiku = "claude-haiku-4-5-20250514"
    case claudeSonnet = "claude-sonnet-4-20250514"
    case claudeOpus = "claude-opus-4-20250514"
    case geminiFlash = "gemini-2.0-flash"

    var id: String { rawValue }

    var provider: AIProvider {
        switch self {
        case .claudeHaiku, .claudeSonnet, .claudeOpus: return .claude
        case .geminiFlash: return .gemini
        }
    }

    var displayName: String {
        switch self {
        case .claudeHaiku: return "Claude Haiku 4.5"
        case .claudeSonnet: return "Claude Sonnet 4"
        case .claudeOpus: return "Claude Opus 4"
        case .geminiFlash: return "Gemini 2.0 Flash"
        }
    }

    var description: String {
        switch self {
        case .claudeHaiku: return "Fastest, most cost-effective"
        case .claudeSonnet: return "Balanced speed and quality"
        case .claudeOpus: return "Highest quality output"
        case .geminiFlash: return "Fast and cost-effective"
        }
    }

    /// The API model ID string sent to the provider
    var modelID: String { rawValue }
}

// MARK: - Legacy enums (kept for compatibility)

enum ClaudeModel: String, CaseIterable, Identifiable, Codable {
    case haiku = "claude-haiku-4-5-20250514"
    case sonnet = "claude-sonnet-4-20250514"
    case opus = "claude-opus-4-20250514"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .haiku: return "Claude Haiku 4.5"
        case .sonnet: return "Claude Sonnet 4"
        case .opus: return "Claude Opus 4"
        }
    }
    var description: String {
        switch self {
        case .haiku: return "Fastest, most cost-effective"
        case .sonnet: return "Balanced speed and quality"
        case .opus: return "Highest quality output"
        }
    }
}

enum GeminiModel: String, CaseIterable, Identifiable, Codable {
    case flash = "gemini-2.0-flash"

    var id: String { rawValue }
    var displayName: String {
        switch self {
        case .flash: return "Gemini 2.0 Flash"
        }
    }
    var description: String {
        switch self {
        case .flash: return "Fast and cost-effective"
        }
    }
}

// MARK: - App Config

struct AppConfig {
    static let defaultModel: AIModel = .claudeHaiku

    // Claude
    static let claudeAPIEndpoint = "https://api.anthropic.com/v1/messages"
    static let anthropicVersion = "2023-06-01"

    // Gemini
    static let geminiAPIEndpoint = "https://generativelanguage.googleapis.com/v1beta/models"

    // Shared
    static let requestTimeout: TimeInterval = 60
    static let maxTokens = 4096
    static let outputDirectory = "AI-Output"
    static let appGroupID = "PHWLZKRBH6.group.com.aifinderhelper"
    static let xpcServiceName = "com.aifinderhelper.xpc"

    // Keychain
    static let keychainService = "com.aifinderhelper.apikey"
    static let keychainAccount = "claude-api-key"
    static let geminiKeychainService = "com.aifinderhelper.gemini-apikey"
    static let geminiKeychainAccount = "gemini-api-key"

    static var outputURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Desktop")
            .appendingPathComponent(outputDirectory)
    }
}
