import Foundation

enum MessageRole: String, Codable {
    case user
    case assistant
    case system
}

struct ChatMessage: Identifiable, Codable {
    let id: UUID
    let role: MessageRole
    var text: String
    let timestamp: Date
    let sourceFileName: String?
    let action: AIAction?
    let tokensUsed: Int?
    let model: String?

    init(
        role: MessageRole,
        text: String,
        sourceFileName: String? = nil,
        action: AIAction? = nil,
        tokensUsed: Int? = nil,
        model: String? = nil
    ) {
        self.id = UUID()
        self.role = role
        self.text = text
        self.timestamp = Date()
        self.sourceFileName = sourceFileName
        self.action = action
        self.tokensUsed = tokensUsed
        self.model = model
    }
}
