import Foundation

struct ClaudeAPIError: Error, LocalizedError {
    let message: String
    let statusCode: Int?

    var errorDescription: String? { message }

    static func networkError(_ error: Error) -> ClaudeAPIError {
        ClaudeAPIError(message: "Network error: \(error.localizedDescription)", statusCode: nil)
    }

    static func invalidResponse() -> ClaudeAPIError {
        ClaudeAPIError(message: "Invalid response from API", statusCode: nil)
    }

    static func noAPIKey() -> ClaudeAPIError {
        ClaudeAPIError(message: "No API key configured. Open Settings to add your key.", statusCode: nil)
    }
}

struct ClaudeResponse: Codable {
    let id: String
    let content: [ContentBlock]
    let model: String
    let usage: Usage

    struct ContentBlock: Codable {
        let type: String
        let text: String?
    }

    struct Usage: Codable {
        let input_tokens: Int
        let output_tokens: Int
    }

    var text: String {
        content.compactMap(\.text).joined()
    }

    var totalTokens: Int {
        usage.input_tokens + usage.output_tokens
    }
}

struct ClaudeErrorResponse: Codable {
    let error: ErrorDetail

    struct ErrorDetail: Codable {
        let type: String
        let message: String
    }
}

final class ClaudeAPIService {
    static let shared = ClaudeAPIService()

    private let session: URLSession
    private let configManager = ConfigManager.shared

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = AppConfig.requestTimeout
        config.timeoutIntervalForResource = AppConfig.requestTimeout * 2
        self.session = URLSession(configuration: config)
    }

    func sendRequest(action: AIAction, content: String) async throws -> ClaudeResponse {
        guard let apiKey = configManager.getAPIKey() else {
            throw ClaudeAPIError.noAPIKey()
        }

        let prompt = action.buildPrompt(with: content)

        var request = URLRequest(url: URL(string: AppConfig.apiEndpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(AppConfig.anthropicVersion, forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": configManager.selectedModel.rawValue,
            "max_tokens": AppConfig.maxTokens,
            "messages": [
                ["role": "user", "content": prompt]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await withRetry(maxAttempts: 3) {
            try await self.session.data(for: request)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw ClaudeAPIError.invalidResponse()
        }

        if httpResponse.statusCode == 200 {
            return try JSONDecoder().decode(ClaudeResponse.self, from: data)
        }

        if let errorResponse = try? JSONDecoder().decode(ClaudeErrorResponse.self, from: data) {
            throw ClaudeAPIError(
                message: errorResponse.error.message,
                statusCode: httpResponse.statusCode
            )
        }

        throw ClaudeAPIError(
            message: "API returned status \(httpResponse.statusCode)",
            statusCode: httpResponse.statusCode
        )
    }

    /// Retry with exponential backoff for rate limits (429) and server errors (5xx)
    private func withRetry(
        maxAttempts: Int,
        operation: @escaping () async throws -> (Data, URLResponse)
    ) async throws -> (Data, URLResponse) {
        var lastError: Error?

        for attempt in 0..<maxAttempts {
            do {
                let (data, response) = try await operation()
                if let http = response as? HTTPURLResponse,
                   http.statusCode == 429 || (http.statusCode >= 500 && http.statusCode < 600) {
                    let delay = pow(2.0, Double(attempt))
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    lastError = ClaudeAPIError(
                        message: "Rate limited or server error",
                        statusCode: http.statusCode
                    )
                    continue
                }
                return (data, response)
            } catch let error as ClaudeAPIError {
                throw error
            } catch {
                if attempt < maxAttempts - 1 {
                    let delay = pow(2.0, Double(attempt))
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    lastError = error
                } else {
                    throw ClaudeAPIError.networkError(error)
                }
            }
        }

        throw lastError.map { ClaudeAPIError.networkError($0) } ?? ClaudeAPIError.invalidResponse()
    }
}
