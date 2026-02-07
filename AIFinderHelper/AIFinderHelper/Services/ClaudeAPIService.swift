import Foundation

// MARK: - Claude API Response Types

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

// MARK: - Claude API Service

final class ClaudeAPIService: AIServiceProtocol {
    static let shared = ClaudeAPIService()

    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = AppConfig.requestTimeout
        config.timeoutIntervalForResource = AppConfig.requestTimeout * 2
        self.session = URLSession(configuration: config)
    }

    func sendRequest(action: AIAction, content: String, model: String, apiKey: String) async throws -> AIResponse {
        let prompt = action.buildPrompt(with: content)

        var request = URLRequest(url: URL(string: AppConfig.claudeAPIEndpoint)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue(AppConfig.anthropicVersion, forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": model,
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
            throw AIServiceError.invalidResponse()
        }

        if httpResponse.statusCode == 200 {
            let claudeResponse = try JSONDecoder().decode(ClaudeResponse.self, from: data)
            return AIResponse(
                text: claudeResponse.text,
                totalTokens: claudeResponse.totalTokens,
                model: claudeResponse.model
            )
        }

        if let errorResponse = try? JSONDecoder().decode(ClaudeErrorResponse.self, from: data) {
            throw AIServiceError(
                message: errorResponse.error.message,
                statusCode: httpResponse.statusCode
            )
        }

        throw AIServiceError(
            message: "Claude API returned status \(httpResponse.statusCode)",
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
                    lastError = AIServiceError(
                        message: "Rate limited or server error",
                        statusCode: http.statusCode
                    )
                    continue
                }
                return (data, response)
            } catch let error as AIServiceError {
                throw error
            } catch {
                if attempt < maxAttempts - 1 {
                    let delay = pow(2.0, Double(attempt))
                    try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                    lastError = error
                } else {
                    throw AIServiceError.networkError(error)
                }
            }
        }

        throw lastError.map { AIServiceError.networkError($0) } ?? AIServiceError.invalidResponse()
    }
}
