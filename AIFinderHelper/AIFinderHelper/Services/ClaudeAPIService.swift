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

/// No longer a singleton — instantiated by AIServiceFactory (DIP).
/// Retry logic extracted to shared RetryHandler (SRP + DRY).
final class ClaudeAPIService: AIServiceProtocol {
    private let session: URLSession

    init() {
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

        let (data, response) = try await RetryHandler.execute(providerName: "Claude") {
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
}
