import SwiftUI

struct ChatBubbleView: View {
    let message: ChatMessage
    var onSave: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if message.role == .user { Spacer(minLength: 40) }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 6) {
                // Role label
                HStack(spacing: 4) {
                    if message.role == .assistant {
                        Image(systemName: "brain")
                            .font(.caption2)
                            .foregroundColor(.accentColor)
                    }
                    Text(roleLabel)
                        .font(.system(.caption2, design: .rounded))
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    if message.role == .user, let action = message.action {
                        Text(action.icon)
                            .font(.caption2)
                    }
                }
                .padding(.horizontal, 4)

                // Message content
                if message.role == .system {
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                        Text(message.text)
                            .font(.system(.callout, design: .rounded))
                            .foregroundColor(.orange)
                    }
                    .padding(12)
                    .background(Color.orange.opacity(0.08))
                    .cornerRadius(12)
                } else if message.role == .assistant {
                    Text(styledAttributedString(from: message.text))
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .textSelection(.enabled)
                        .lineSpacing(6)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                } else {
                    Text(message.text)
                        .font(.system(size: 14, weight: .regular, design: .rounded))
                        .textSelection(.enabled)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 12)
                        .background(Color.accentColor)
                        .foregroundColor(.white)
                        .cornerRadius(14)
                }

                // Footer: tokens + save button (assistant only)
                if message.role == .assistant {
                    HStack(spacing: 12) {
                        if let tokens = message.tokensUsed {
                            Text("\(tokens) tokens")
                                .font(.system(.caption2, design: .rounded))
                                .foregroundColor(.secondary)
                        }
                        if let model = message.model {
                            Text(model)
                                .font(.system(.caption2, design: .rounded))
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        if SubscriptionManager.shared.isFeatureUnlocked(.exportSave) {
                            Button(action: { onSave?() }) {
                                Label("Save", systemImage: "square.and.arrow.down")
                                    .font(.system(.caption, design: .rounded))
                            }
                            .buttonStyle(.plain)
                            .foregroundColor(.accentColor)
                        } else {
                            Label("Save", systemImage: "lock.fill")
                                .font(.system(.caption2, design: .rounded))
                                .foregroundColor(.secondary)
                                .help("Upgrade to Pro to save responses")
                        }
                    }
                    .padding(.horizontal, 6)
                }
            }

            if message.role == .assistant || message.role == .system { Spacer(minLength: 40) }
        }
    }

    private var roleLabel: String {
        switch message.role {
        case .user: return "You"
        case .assistant: return "AI"
        case .system: return "System"
        }
    }

    /// Convert Markdown text to styled AttributedString with bold words in blue
    private func styledAttributedString(from text: String) -> AttributedString {
        do {
            var attributed = try AttributedString(
                markdown: text,
                options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
            )

            // Make bold/strong runs appear in blue
            for run in attributed.runs {
                if let inlinePresentationIntent = run.inlinePresentationIntent,
                   inlinePresentationIntent.contains(.stronglyEmphasized) {
                    let range = run.range
                    attributed[range].foregroundColor = .blue
                }
            }

            return attributed
        } catch {
            return AttributedString(text)
        }
    }
}

#if DEBUG
extension ChatMessage {
    static let previewUser = ChatMessage(
        role: .user,
        text: "Hello! Can you help me with SwiftUI previews?",
        action: nil,
        tokensUsed: nil,
        model: nil
    )

    static let previewAssistant = ChatMessage(
        role: .assistant,
        text: "**Sure!** SwiftUI previews are easy to add.\n\nJust use `#Preview`.",
        action: nil,
        tokensUsed: 123,
        model: "gpt-4"
    )

    static let previewSystem = ChatMessage(
        role: .system,
        text: "Something went wrong while loading messages.",
        action: nil,
        tokensUsed: nil,
        model: nil
    )
}
#endif

#Preview("User message") {
    ChatBubbleView(message: .previewUser)
        .padding()
        .frame(width: 400)
}

#Preview("Assistant message") {
    ChatBubbleView(message: .previewAssistant)
        .padding()
        .frame(width: 400)
}

#Preview("System message") {
    ChatBubbleView(message: .previewSystem)
        .padding()
        .frame(width: 400)
}
