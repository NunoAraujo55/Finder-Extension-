import Foundation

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

struct AppConfig {
    static let defaultModel: ClaudeModel = .haiku
    static let apiEndpoint = "https://api.anthropic.com/v1/messages"
    static let anthropicVersion = "2023-06-01"
    static let requestTimeout: TimeInterval = 30
    static let maxTokens = 4096
    static let outputDirectory = "AI-Output"
    static let keychainService = "com.aifinderhelper.apikey"
    static let keychainAccount = "claude-api-key"
    static let appGroupID = "group.com.aifinderhelper"
    static let xpcServiceName = "com.aifinderhelper.xpc"

    static var outputURL: URL {
        FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Desktop")
            .appendingPathComponent(outputDirectory)
    }
}
