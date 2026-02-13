import SwiftUI

struct ChatWindowView: View {
    @ObservedObject var viewModel: ChatViewModel
    @State private var scrollTarget: UUID?

    private var headings: [OutlineHeading] {
        OutlineParser.extractHeadings(from: viewModel.conversation.messages)
    }

    var body: some View {
        HStack(spacing: 0) {
            // Sidebar (Pro feature)
            if !headings.isEmpty {
                if SubscriptionManager.shared.isFeatureUnlocked(.outlineSidebar) {
                    OutlineSidebarView(headings: headings) { heading in
                        scrollTarget = heading.messageID
                    }
                    Divider()
                } else {
                    VStack {
                        Spacer()
                        UpgradePromptView(feature: .outlineSidebar)
                            .padding(12)
                        Spacer()
                    }
                    .frame(width: 180)
                    .background(Color(nsColor: .controlBackgroundColor).opacity(0.5))
                    Divider()
                }
            }

            // Main content
            VStack(spacing: 0) {
                chatHeader
                Divider()

                if viewModel.conversation.messages.isEmpty && !viewModel.isProcessing {
                    emptyState
                } else {
                    ChatMessageListView(viewModel: viewModel, scrollTarget: $scrollTarget)
                }

                Divider()
                ChatInputView(viewModel: viewModel)
            }
        }
        .frame(minWidth: 600, minHeight: 400)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Header

    private var chatHeader: some View {
        HStack(spacing: 8) {
            Image(systemName: "brain")
                .font(.title3)
                .foregroundColor(.accentColor)

            if let fileName = viewModel.conversation.sourceFileURL?.lastPathComponent {
                Image(systemName: "doc.text")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(fileName)
                    .font(.callout)
                    .lineLimit(1)
                    .foregroundColor(.primary)
            } else {
                Text("AI Finder Helper")
                    .font(.callout)
                    .fontWeight(.medium)
            }

            Spacer()

            if viewModel.isProcessing {
                ProgressView()
                    .controlSize(.small)
                Text("Processing...")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Text(ConfigManager.shared.currentModelDisplayName)
                .font(.caption2)
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.secondary.opacity(0.08))
                .cornerRadius(6)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 40))
                .foregroundColor(.secondary.opacity(0.4))
            Text("No conversation yet")
                .font(.title3)
                .foregroundColor(.secondary)
            Text("Right-click a file in Finder to start,\nor type a message below")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .frame(maxWidth: .infinity)
        .background(Color(nsColor: .textBackgroundColor))
    }
}
