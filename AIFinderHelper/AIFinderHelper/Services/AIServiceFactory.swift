import Foundation

// MARK: - Protocol (OCP: open for extension, closed for modification)

/// Factory that resolves the correct AI service for a provider.
/// Adding a new provider only requires registering a new service — no existing code changes.
protocol AIServiceResolving {
    func service(for provider: AIProvider) -> AIServiceProtocol
}

// MARK: - Implementation

final class AIServiceFactory: AIServiceResolving {
    static let shared = AIServiceFactory()

    private var registry: [AIProvider: AIServiceProtocol] = [:]

    private init() {
        // Register built-in providers
        register(ClaudeAPIService(), for: .claude)
        register(GeminiAPIService(), for: .gemini)
    }

    /// Register or replace a service for a provider
    func register(_ service: AIServiceProtocol, for provider: AIProvider) {
        registry[provider] = service
    }

    func service(for provider: AIProvider) -> AIServiceProtocol {
        guard let service = registry[provider] else {
            fatalError("No AI service registered for provider: \(provider.displayName)")
        }
        return service
    }
}
