import Foundation

// MARK: - Gemini API Response Types

struct GeminiResponse: Codable {
    let candidates: [Candidate]?
    let usageMetadata: UsageMetadata?
    let modelVersion: String?

    struct Candidate: Codable {
        let content: Content?
        let finishReason: String?
    }

    struct Content: Codable {
        let parts: [Part]?
        let role: String?
    }

    struct Part: Codable {
        let text: String?
    }

    struct UsageMetadata: Codable {
        let promptTokenCount: Int?
        let candidatesTokenCount: Int?
        let totalTokenCount: Int?
    }

    var text: String {
        candidates?.first?.content?.parts?.compactMap(\.text).joined() ?? ""
    }

    var totalTokens: Int {
        usageMetadata?.totalTokenCount ?? 0
    }
}

struct GeminiErrorResponse: Codable {
    let error: ErrorDetail

    struct ErrorDetail: Codable {
        let code: Int
        let message: String
        let status: String?
    }
}

// MARK: - Gemini API Service

final class GeminiAPIService: AIServiceProtocol {
    static let shared = GeminiAPIService()

    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = AppConfig.requestTimeout
        config.timeoutIntervalForResource = AppConfig.requestTimeout * 2
        self.session = URLSession(configuration: config)
    }

    func sendRequest(action: AIAction, content: String, model: String, apiKey: String) async throws -> AIResponse {
        let prompt = action.buildPrompt(with: content)

        // Gemini REST API: POST https://generativelanguage.googleapis.com/v1beta/models/{model}:generateContent?key={apiKey}
        let urlString = "\(AppConfig.geminiAPIEndpoint)/\(model):generateContent?key=\(apiKey)"
        guard let url = URL(string: urlString) else {
            throw AIServiceError(message: "Invalid Gemini API URL", statusCode: nil)
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        ["text": prompt]
                    ]
                ]
            ],
            "generationConfig": [
                "maxOutputTokens": AppConfig.maxTokens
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
            let geminiResponse = try JSONDecoder().decode(GeminiResponse.self, from: data)

            guard !geminiResponse.text.isEmpty else {
                throw AIServiceError(message: "Gemini returned empty response", statusCode: nil)
            }

            return AIResponse(
                text: geminiResponse.text,
                totalTokens: geminiResponse.totalTokens,
                model: model
            )
        }

        if let errorResponse = try? JSONDecoder().decode(GeminiErrorResponse.self, from: data) {
            throw AIServiceError(
                message: errorResponse.error.message,
                statusCode: errorResponse.error.code
            )
        }

        throw AIServiceError(
            message: "Gemini API returned status \(httpResponse.statusCode)",
            statusCode: httpResponse.statusCode
        )
    }

    /// Retry with exponential backoff for rate limits (429) and server errors (5xx)
    private func withRetry(
        maxAttempts: Int,
        operation: @escaping () async throws -> (Data, URLResponse)
    ) async throws -> (Data, URLResponse) {
        var lastStatusCode: Int?
        var lastResponseBody: String?
        var lastError: Error?

        for attempt in 0..<maxAttempts {
            do {
                let (data, response) = try await operation()
                if let http = response as? HTTPURLResponse,
                   http.statusCode == 429 || (http.statusCode >= 500 && http.statusCode < 600) {
                    lastStatusCode = http.statusCode
                    lastResponseBody = String(data: data, encoding: .utf8)
                    if attempt < maxAttempts - 1 {
                        let delay = pow(2.0, Double(attempt))
                        try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                        continue
                    }
                    // Last attempt — parse and throw the actual error
                    if let errorResponse = try? JSONDecoder().decode(GeminiErrorResponse.self, from: data) {
                        throw AIServiceError(
                            message: "Gemini API error (\(http.statusCode)): \(errorResponse.error.message)",
                            statusCode: http.statusCode
                        )
                    }
                    throw AIServiceError(
                        message: "Gemini API error \(http.statusCode): \(lastResponseBody ?? "unknown")",
                        statusCode: http.statusCode
                    )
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

        throw AIServiceError(
            message: "Gemini API failed after \(maxAttempts) retries (status \(lastStatusCode ?? 0))",
            statusCode: lastStatusCode
        )
    }
}
