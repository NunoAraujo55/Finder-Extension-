import SwiftUI

struct ChatWindowView: View {
    @ObservedObject var viewModel: ChatViewModel

    var body: some View {
        VStack(spacing: 0) {
            // Header
            chatHeader
            Divider()

            // Messages or empty state
            if viewModel.conversation.messages.isEmpty && !viewModel.isProcessing {
                emptyState
            } else {
                ChatMessageListView(viewModel: viewModel)
            }

            Divider()

            // Input
            ChatInputView(viewModel: viewModel)
        }
        .frame(minWidth: 500, minHeight: 400)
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

            // Model badge
            Text(ConfigManager.shared.currentModelDisplayName)
                .font(.caption2)
                .foregroundColor(.secondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(Color.secondary.opacity(0.1))
                .cornerRadius(6)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }

    // MARK: - Empty State

    private var emptyState: some View {
        VStack(spacing: 12) {
            Spacer()
            Image(systemName: "bubble.left.and.bubble.right")
                .font(.system(size: 40))
                .foregroundColor(.secondary.opacity(0.5))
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
    }
}
