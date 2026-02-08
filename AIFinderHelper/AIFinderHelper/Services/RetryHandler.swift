import Foundation

/// Shared retry logic with exponential backoff for HTTP requests.
/// Retries on 429 (rate limit) and 5xx (server error) responses.
enum RetryHandler {

    /// Execute an HTTP request with retry logic.
    /// - Parameters:
    ///   - maxAttempts: Maximum number of attempts (default 3)
    ///   - providerName: Name used in error messages (e.g. "Claude", "Gemini")
    ///   - operation: The async operation that returns (Data, URLResponse)
    /// - Returns: The successful (Data, URLResponse) pair
    static func execute(
        maxAttempts: Int = 3,
        providerName: String,
        operation: @escaping () async throws -> (Data, URLResponse)
    ) async throws -> (Data, URLResponse) {
        var lastError: Error?
        var lastStatusCode: Int?
        var lastResponseData: Data?

        for attempt in 0..<maxAttempts {
            do {
                let (data, response) = try await operation()

                if let http = response as? HTTPURLResponse,
                   http.statusCode == 429 || (http.statusCode >= 500 && http.statusCode < 600) {
                    lastStatusCode = http.statusCode
                    lastResponseData = data

                    if attempt < maxAttempts - 1 {
                        let delay = pow(2.0, Double(attempt))
                        try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
                        continue
                    }

                    // Last attempt — return the error response so the caller can parse it
                    return (data, response)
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
            message: "\(providerName) API failed after \(maxAttempts) retries (status \(lastStatusCode ?? 0))",
            statusCode: lastStatusCode
        )
    }
}
