import SwiftUI

/// Represents a heading extracted from the AI response Markdown
struct OutlineHeading: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let level: Int // 1 = #, 2 = ##, 3 = ### or **bold line**
    let messageID: UUID
}

/// Notion-style sidebar that shows headings from AI responses
struct OutlineSidebarView: View {
    let headings: [OutlineHeading]
    var onSelect: ((OutlineHeading) -> Void)?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Sidebar header
            Text("Outline")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.secondary)
                .textCase(.uppercase)
                .padding(.horizontal, 16)
                .padding(.top, 14)
                .padding(.bottom, 10)

            Divider()

            if headings.isEmpty {
                VStack(spacing: 8) {
                    Spacer()
                    Image(systemName: "list.bullet.indent")
                        .font(.title2)
                        .foregroundColor(.secondary.opacity(0.4))
                    Text("Headings will\nappear here")
                        .font(.caption)
                        .foregroundColor(.secondary.opacity(0.6))
                        .multilineTextAlignment(.center)
                    Spacer()
                }
                .frame(maxWidth: .infinity)
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(headings) { heading in
                            Button(action: { onSelect?(heading) }) {
                                Text(heading.title)
                                    .font(.caption)
                                    .foregroundColor(.primary.opacity(0.8))
                                    .lineLimit(2)
                                    .padding(.leading, indentation(for: heading.level))
                                    .padding(.trailing, 8)
                                    .padding(.vertical, 6)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .background(Color.primary.opacity(0.00001)) // hit target
                            .cornerRadius(4)
                            .padding(.horizontal, 8)
                        }
                    }
                    .padding(.vertical, 8)
                }
            }
        }
        .frame(width: 180)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
    }

    private func indentation(for level: Int) -> CGFloat {
        switch level {
        case 1: return 8
        case 2: return 20
        default: return 32
        }
    }
}

// MARK: - Heading Extraction

enum OutlineParser {
    /// Extracts headings from all assistant messages in a conversation
    static func extractHeadings(from messages: [ChatMessage]) -> [OutlineHeading] {
        var headings: [OutlineHeading] = []

        for message in messages where message.role == .assistant {
            let lines = message.text.components(separatedBy: "\n")

            for line in lines {
                let trimmed = line.trimmingCharacters(in: .whitespaces)

                // Match Markdown headings: # Title, ## Title, ### Title
                if trimmed.hasPrefix("###") {
                    let title = trimmed
                        .replacingOccurrences(of: "^#{1,3}\\s*", with: "", options: .regularExpression)
                        .trimmingCharacters(in: .whitespaces)
                    if !title.isEmpty {
                        headings.append(OutlineHeading(title: title, level: 3, messageID: message.id))
                    }
                } else if trimmed.hasPrefix("##") {
                    let title = trimmed
                        .replacingOccurrences(of: "^#{1,2}\\s*", with: "", options: .regularExpression)
                        .trimmingCharacters(in: .whitespaces)
                    if !title.isEmpty {
                        headings.append(OutlineHeading(title: title, level: 2, messageID: message.id))
                    }
                } else if trimmed.hasPrefix("#") {
                    let title = trimmed
                        .replacingOccurrences(of: "^#\\s*", with: "", options: .regularExpression)
                        .trimmingCharacters(in: .whitespaces)
                    if !title.isEmpty {
                        headings.append(OutlineHeading(title: title, level: 1, messageID: message.id))
                    }
                }
                // Match bold lines as section headers: **Title** (standalone bold line)
                else if trimmed.hasPrefix("**") && trimmed.hasSuffix("**") && trimmed.count > 4 {
                    let title = String(trimmed.dropFirst(2).dropLast(2))
                        .trimmingCharacters(in: .whitespaces)
                    if !title.isEmpty && title.count < 100 {
                        headings.append(OutlineHeading(title: title, level: 2, messageID: message.id))
                    }
                }
            }
        }

        return headings
    }
}
