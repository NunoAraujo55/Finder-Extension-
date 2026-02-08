import Foundation

struct Conversation: Identifiable {
    let id: UUID
    var messages: [ChatMessage]
    let startedAt: Date
    var sourceFileURL: URL?
    var originalAction: AIAction?
    var fileContent: String?

    init(sourceFileURL: URL? = nil, originalAction: AIAction? = nil, fileContent: String? = nil) {
        self.id = UUID()
        self.messages = []
        self.startedAt = Date()
        self.sourceFileURL = sourceFileURL
        self.originalAction = originalAction
        self.fileContent = fileContent
    }

    mutating func addMessage(_ message: ChatMessage) {
        messages.append(message)
    }
}
