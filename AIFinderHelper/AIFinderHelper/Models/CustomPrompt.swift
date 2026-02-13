import Foundation

/// A user-created custom prompt (Pro feature)
struct CustomPrompt: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var icon: String          // SF Symbol name
    var promptTemplate: String // Must contain {content} placeholder

    init(id: UUID = UUID(), name: String, icon: String = "star", promptTemplate: String) {
        self.id = id
        self.name = name
        self.icon = icon
        self.promptTemplate = promptTemplate
    }

    func buildPrompt(with content: String) -> String {
        promptTemplate.replacingOccurrences(of: "{content}", with: content)
    }
}
