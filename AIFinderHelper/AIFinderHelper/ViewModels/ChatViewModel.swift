import Foundation
import Combine
import AppKit

@MainActor
final class ChatViewModel: ObservableObject {

    // MARK: - Published State

    @Published var conversation: Conversation
    @Published var inputText: String = ""
    @Published var isProcessing: Bool = false
    @Published var errorMessage: String?

    // MARK: - Dependencies (DIP)

    private let fileReader: FileReading
    private let resultWriter: ResultWriting
    private let serviceFactory: AIServiceResolving
    private let keychain: APIKeyManaging
    private let configManager: ConfigManager
    private let usageRepository: UsageTracking

    // MARK: - Init

    init(
        conversation: Conversation = Conversation(),
        fileReader: FileReading = FileReader(),
        resultWriter: ResultWriting = ResultWriter(),
        serviceFactory: AIServiceResolving = AIServiceFactory.shared,
        keychain: APIKeyManaging = KeychainManager.shared,
        configManager: ConfigManager = ConfigManager.shared,
        usageRepository: UsageTracking = UsageRepository.shared
    ) {
        self.conversation = conversation
        self.fileReader = fileReader
        self.resultWriter = resultWriter
        self.serviceFactory = serviceFactory
        self.keychain = keychain
        self.configManager = configManager
        self.usageRepository = usageRepository
    }

    // MARK: - Finder-Triggered Processing

    func startFromFinder(fileURL: URL, action: AIAction) {
        conversation.sourceFileURL = fileURL
        conversation.originalAction = action

        let userMessage = ChatMessage(
            role: .user,
            text: "\(action.title): \(fileURL.lastPathComponent)",
            sourceFileName: fileURL.lastPathComponent,
            action: action
        )
        conversation.addMessage(userMessage)

        Task { await processFileAction(fileURL: fileURL, action: action) }
    }

    // MARK: - Follow-Up from Chat Input

    func sendFollowUp() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty, !isProcessing else { return }
        inputText = ""

        let userMessage = ChatMessage(role: .user, text: text)
        conversation.addMessage(userMessage)

        Task { await processFollowUp(prompt: text) }
    }

    // MARK: - Save/Download Response

    func saveResponse(_ message: ChatMessage) -> URL? {
        guard message.role == .assistant else { return nil }

        let action = message.action ?? conversation.originalAction ?? .summarize
        let sourceFile = conversation.sourceFileURL?.lastPathComponent ?? "chat"
        let provider = configManager.selectedProvider
        let model = configManager.selectedModel

        return try? resultWriter.saveResult(
            text: message.text,
            action: action,
            sourceFileName: sourceFile,
            providerName: provider.displayName,
            modelName: model.displayName
        )
    }

    // MARK: - Private: File Action Processing

    private func processFileAction(fileURL: URL, action: AIAction) async {
        isProcessing = true
        errorMessage = nil

        do {
            let content = try fileReader.readContent(at: fileURL)

            guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw FileProcessorError.emptyFile(fileURL.lastPathComponent)
            }

            conversation.fileContent = content

            let provider = configManager.selectedProvider
            let model = configManager.selectedModel

            guard let apiKey = keychain.getAPIKey(for: provider) else {
                throw AIServiceError.noAPIKey(provider: provider)
            }

            let service = serviceFactory.service(for: provider)
            let response = try await service.sendRequest(
                action: action,
                content: content,
                model: model.modelID,
                apiKey: apiKey
            )

            let assistantMessage = ChatMessage(
                role: .assistant,
                text: response.text,
                action: action,
                tokensUsed: response.totalTokens,
                model: response.model
            )
            conversation.addMessage(assistantMessage)

            let result = ProcessingResult(
                action: action,
                sourceFile: fileURL.lastPathComponent,
                outputFile: "chat",
                tokensUsed: response.totalTokens,
                model: response.model
            )
            usageRepository.recordResult(result)

        } catch {
            errorMessage = error.localizedDescription
            let errorMsg = ChatMessage(role: .system, text: "Error: \(error.localizedDescription)")
            conversation.addMessage(errorMsg)
        }

        isProcessing = false
    }

    // MARK: - Private: Follow-Up Processing

    private func processFollowUp(prompt: String) async {
        isProcessing = true
        errorMessage = nil

        do {
            let provider = configManager.selectedProvider
            let model = configManager.selectedModel

            guard let apiKey = keychain.getAPIKey(for: provider) else {
                throw AIServiceError.noAPIKey(provider: provider)
            }

            let contextPrompt = buildContextualPrompt(newUserPrompt: prompt)

            let service = serviceFactory.service(for: provider)
            let response = try await service.sendRequest(
                action: .freeform,
                content: contextPrompt,
                model: model.modelID,
                apiKey: apiKey
            )

            let assistantMessage = ChatMessage(
                role: .assistant,
                text: response.text,
                tokensUsed: response.totalTokens,
                model: response.model
            )
            conversation.addMessage(assistantMessage)

            let result = ProcessingResult(
                action: conversation.originalAction ?? .freeform,
                sourceFile: conversation.sourceFileURL?.lastPathComponent ?? "follow-up",
                outputFile: "chat",
                tokensUsed: response.totalTokens,
                model: response.model
            )
            usageRepository.recordResult(result)

        } catch {
            errorMessage = error.localizedDescription
            let errorMsg = ChatMessage(role: .system, text: "Error: \(error.localizedDescription)")
            conversation.addMessage(errorMsg)
        }

        isProcessing = false
    }

    // MARK: - Context Builder

    private func buildContextualPrompt(newUserPrompt: String) -> String {
        var context = ""

        // Include original file content if available (cap at 8000 chars)
        if let fileContent = conversation.fileContent,
           let fileName = conversation.sourceFileURL?.lastPathComponent {
            let truncated = String(fileContent.prefix(8000))
            context += "Original document (\(fileName)):\n\(truncated)\n\n"
        }

        // Include conversation history (last 10 messages)
        let recentMessages = conversation.messages.suffix(10)
        if !recentMessages.isEmpty {
            context += "Conversation so far:\n"
            for msg in recentMessages where msg.role != .system {
                let roleLabel = msg.role == .user ? "User" : "Assistant"
                context += "\(roleLabel): \(msg.text)\n\n"
            }
        }

        context += "User's new question: \(newUserPrompt)"
        return context
    }
}
