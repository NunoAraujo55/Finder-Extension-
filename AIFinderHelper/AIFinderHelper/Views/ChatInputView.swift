import SwiftUI

struct ChatInputView: View {
    @ObservedObject var viewModel: ChatViewModel

    var body: some View {
        HStack(spacing: 12) {
            TextField("Type a follow-up...", text: $viewModel.inputText)
                .textFieldStyle(.roundedBorder)
                .font(.body)
                .onSubmit { viewModel.sendFollowUp() }
                .disabled(viewModel.isProcessing)

            Button(action: { viewModel.sendFollowUp() }) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundColor(canSend ? .accentColor : .gray.opacity(0.4))
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private var canSend: Bool {
        !viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !viewModel.isProcessing
    }
}
