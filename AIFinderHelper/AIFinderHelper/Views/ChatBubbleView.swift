import SwiftUI

struct ChatBubbleView: View {
    let message: ChatMessage
    var onSave: (() -> Void)?

    var body: some View {
        HStack(alignment: .top, spacing: 0) {
            if message.role == .user { Spacer(minLength: 60) }

            VStack(alignment: message.role == .user ? .trailing : .leading, spacing: 4) {
                // Role label
                HStack(spacing: 4) {
                    if message.role == .assistant {
                        Image(systemName: "brain")
                            .font(.caption2)
                            .foregroundColor(.accentColor)
                    }
                    Text(roleLabel)
                        .font(.caption2)
                        .fontWeight(.medium)
                        .foregroundColor(.secondary)
                    if message.role == .user, let action = message.action {
                        Text(action.icon)
                            .font(.caption2)
                    }
                }

                // Message content
                if message.role == .system {
                    // System/error messages
                    HStack(spacing: 6) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .font(.caption)
                            .foregroundColor(.orange)
                        Text(message.text)
                            .font(.callout)
                            .foregroundColor(.orange)
                    }
                    .padding(10)
                    .background(Color.orange.opacity(0.1))
                    .cornerRadius(10)
                } else if message.role == .assistant {
                    // Render Markdown for AI responses
                    Text(markdownAttributedString(from: message.text))
                        .font(.body)
                        .textSelection(.enabled)
                        .padding(12)
                        .background(bubbleBackground)
                        .cornerRadius(14)
                } else {
                    // Plain text for user messages
                    Text(message.text)
                        .font(.body)
                        .textSelection(.enabled)
                        .padding(12)
                        .background(bubbleBackground)
                        .foregroundColor(bubbleForeground)
                        .cornerRadius(14)
                }

                // Footer: tokens + save button (assistant only)
                if message.role == .assistant {
                    HStack(spacing: 12) {
                        if let tokens = message.tokensUsed {
                            Text("\(tokens) tokens")
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        if let model = message.model {
                            Text(model)
                                .font(.caption2)
                                .foregroundColor(.secondary)
                        }
                        Spacer()
                        Button(action: { onSave?() }) {
                            Label("Save", systemImage: "square.and.arrow.down")
                                .font(.caption)
                        }
                        .buttonStyle(.plain)
                        .foregroundColor(.accentColor)
                    }
                    .padding(.horizontal, 4)
                }
            }

            if message.role == .assistant || message.role == .system { Spacer(minLength: 60) }
        }
    }

    private var roleLabel: String {
        switch message.role {
        case .user: return "You"
        case .assistant: return "AI"
        case .system: return "System"
        }
    }

    private var bubbleBackground: Color {
        switch message.role {
        case .user: return .accentColor
        case .assistant: return Color(nsColor: .controlBackgroundColor)
        case .system: return .orange.opacity(0.1)
        }
    }

    private var bubbleForeground: Color {
        switch message.role {
        case .user: return .white
        case .assistant: return .primary
        case .system: return .orange
        }
    }

    /// Convert Markdown string to AttributedString for rich rendering
    private func markdownAttributedString(from text: String) -> AttributedString {
        do {
            var attributed = try AttributedString(
                markdown: text,
                options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)
            )
            return attributed
        } catch {
            // Fallback to plain text if parsing fails
            return AttributedString(text)
        }
    }
}
