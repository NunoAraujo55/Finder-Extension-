import Foundation

struct ProcessingResult: Identifiable, Codable {
    let id: UUID
    let action: AIAction
    let sourceFile: String
    let outputFile: String
    let timestamp: Date
    let tokensUsed: Int
    let model: String
    let success: Bool
    let errorMessage: String?

    init(
        action: AIAction,
        sourceFile: String,
        outputFile: String,
        tokensUsed: Int,
        model: String,
        success: Bool = true,
        errorMessage: String? = nil
    ) {
        self.id = UUID()
        self.action = action
        self.sourceFile = sourceFile
        self.outputFile = outputFile
        self.timestamp = Date()
        self.tokensUsed = tokensUsed
        self.model = model
        self.success = success
        self.errorMessage = errorMessage
    }
}

struct UsageStats: Codable {
    var totalRequests: Int = 0
    var totalTokens: Int = 0
    var results: [ProcessingResult] = []

    var todayRequests: Int {
        let calendar = Calendar.current
        return results.filter { calendar.isDateInToday($0.timestamp) }.count
    }

    var todayTokens: Int {
        let calendar = Calendar.current
        return results.filter { calendar.isDateInToday($0.timestamp) }
            .reduce(0) { $0 + $1.tokensUsed }
    }

    mutating func add(_ result: ProcessingResult) {
        results.append(result)
        totalRequests += 1
        totalTokens += result.tokensUsed
    }
}
