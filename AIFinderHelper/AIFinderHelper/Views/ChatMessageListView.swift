import SwiftUI

struct ChatMessageListView: View {
    @ObservedObject var viewModel: ChatViewModel
    @Binding var scrollTarget: UUID?

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                HStack {
                    Spacer(minLength: 0)
                    LazyVStack(alignment: .leading, spacing: 20) {
                        ForEach(viewModel.conversation.messages) { message in
                            ChatBubbleView(message: message, onSave: {
                                if let url = viewModel.saveResponse(message) {
                                    NSWorkspace.shared.activateFileViewerSelecting([url])
                                }
                            })
                            .id(message.id)
                        }

                        // Processing indicator
                        if viewModel.isProcessing {
                            HStack(spacing: 8) {
                                ProgressView()
                                    .controlSize(.small)
                                Text("Thinking...")
                                    .font(.system(.callout, design: .rounded))
                                    .foregroundColor(.secondary)
                            }
                            .padding(.leading, 4)
                            .id("processing-indicator")
                        }
                    }
                    .frame(maxWidth: 480)
                    .padding(.vertical, 20)
                    Spacer(minLength: 0)
                }
            }
            .background(Color(nsColor: .textBackgroundColor))
            .onChange(of: viewModel.conversation.messages.count) { _ in
                scrollToBottom(proxy: proxy)
            }
            .onChange(of: viewModel.isProcessing) { _ in
                scrollToBottom(proxy: proxy)
            }
            .onChange(of: scrollTarget) { target in
                guard let target = target else { return }
                withAnimation(.easeInOut(duration: 0.3)) {
                    proxy.scrollTo(target, anchor: .top)
                }
                // Reset to allow re-selecting the same heading
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                    scrollTarget = nil
                }
            }
        }
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
            withAnimation(.easeOut(duration: 0.2)) {
                if viewModel.isProcessing {
                    proxy.scrollTo("processing-indicator", anchor: .bottom)
                } else if let lastID = viewModel.conversation.messages.last?.id {
                    proxy.scrollTo(lastID, anchor: .bottom)
                }
            }
        }
    }
}
