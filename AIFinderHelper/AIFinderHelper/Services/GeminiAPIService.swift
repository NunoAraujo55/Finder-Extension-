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

/// No longer a singleton — instantiated by AIServiceFactory (DIP).
/// Retry logic extracted to shared RetryHandler (SRP + DRY).
final class GeminiAPIService: AIServiceProtocol {
    private let session: URLSession

    init() {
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

        let (data, response) = try await RetryHandler.execute(providerName: "Gemini") {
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
}
