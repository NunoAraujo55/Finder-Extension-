import Foundation

/// Unified response from any AI provider
struct AIResponse {
    let text: String
    let totalTokens: Int
    let model: String
}

/// Common error type for all AI providers
struct AIServiceError: Error, LocalizedError {
    let message: String
    let statusCode: Int?

    var errorDescription: String? { message }

    static func networkError(_ error: Error) -> AIServiceError {
        AIServiceError(message: "Network error: \(error.localizedDescription)", statusCode: nil)
    }

    static func invalidResponse() -> AIServiceError {
        AIServiceError(message: "Invalid response from API", statusCode: nil)
    }

    static func noAPIKey(provider: AIProvider) -> AIServiceError {
        AIServiceError(message: "No \(provider.displayName) API key configured. Open Settings to add your key.", statusCode: nil)
    }
}

/// Protocol that all AI services must conform to
protocol AIServiceProtocol {
    func sendRequest(action: AIAction, content: String, model: String, apiKey: String) async throws -> AIResponse
}
