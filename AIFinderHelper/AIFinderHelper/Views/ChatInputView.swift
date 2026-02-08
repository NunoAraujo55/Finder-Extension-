import SwiftUI

struct ChatInputView: View {
    @ObservedObject var viewModel: ChatViewModel

    var body: some View {
        HStack(spacing: 10) {
            TextField("Type a follow-up...", text: $viewModel.inputText)
                .textFieldStyle(.roundedBorder)
                .font(.body)
                .onSubmit { viewModel.sendFollowUp() }
                .disabled(viewModel.isProcessing)

            Button(action: { viewModel.sendFollowUp() }) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.title2)
                    .foregroundColor(canSend ? .accentColor : .gray)
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
        }
        .padding(12)
    }

    private var canSend: Bool {
        !viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            && !viewModel.isProcessing
    }
}
