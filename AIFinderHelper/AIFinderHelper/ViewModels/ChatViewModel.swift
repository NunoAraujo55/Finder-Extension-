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
    @Published var quotaExhausted: Bool = false

    // MARK: - Dependencies (DIP)

    private let fileReader: FileReading
    private let resultWriter: ResultWriting
    private let serviceFactory: AIServiceResolving
    private let keychain: APIKeyManaging
    private let configManager: ConfigManager
    private let usageRepository: UsageTracking
    private let subscriptionManager: SubscriptionManaging

    // MARK: - Init

    init(
        conversation: Conversation = Conversation(),
        fileReader: FileReading = FileReader(),
        resultWriter: ResultWriting = ResultWriter(),
        serviceFactory: AIServiceResolving = AIServiceFactory.shared,
        keychain: APIKeyManaging = KeychainManager.shared,
        configManager: ConfigManager = ConfigManager.shared,
        usageRepository: UsageTracking = UsageRepository.shared,
        subscriptionManager: SubscriptionManaging = SubscriptionManager.shared
    ) {
        self.conversation = conversation
        self.fileReader = fileReader
        self.resultWriter = resultWriter
        self.serviceFactory = serviceFactory
        self.keychain = keychain
        self.configManager = configManager
        self.usageRepository = usageRepository
        self.subscriptionManager = subscriptionManager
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

    // MARK: - Custom Prompt from Finder

    func startFromFinderCustomPrompt(fileURL: URL, promptID: UUID) {
        guard let customPrompt = CustomPromptManager.shared.prompt(byID: promptID) else {
            errorMessage = "Custom prompt not found"
            return
        }

        conversation.sourceFileURL = fileURL

        let userMessage = ChatMessage(
            role: .user,
            text: "\(customPrompt.name): \(fileURL.lastPathComponent)",
            sourceFileName: fileURL.lastPathComponent
        )
        conversation.addMessage(userMessage)

        Task { await processCustomPrompt(fileURL: fileURL, customPrompt: customPrompt) }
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

    // MARK: - Save/Download Response (Pro feature)

    func saveResponse(_ message: ChatMessage) -> URL? {
        guard message.role == .assistant else { return nil }

        // Gate behind Pro
        guard subscriptionManager.isFeatureUnlocked(.exportSave) else { return nil }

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

    // MARK: - API Key Resolution

    private func resolveAPIKey(for provider: AIProvider) throws -> (key: String, isManaged: Bool) {
        // If managed key is enabled, use managed key with quota check
        if subscriptionManager.isManagedKeyEnabled {
            guard subscriptionManager.canPerformManagedKeyAction() else {
                quotaExhausted = true
                throw QuotaError.dailyLimitReached
            }
            guard let managedKey = subscriptionManager.managedAPIKey(for: provider) else {
                throw AIServiceError.noAPIKey(provider: provider)
            }
            return (managedKey, true)
        }

        // Otherwise use user's own key from keychain
        guard let userKey = keychain.getAPIKey(for: provider) else {
            throw AIServiceError.noAPIKey(provider: provider)
        }
        return (userKey, false)
    }

    // MARK: - Private: File Action Processing

    private func processFileAction(fileURL: URL, action: AIAction) async {
        isProcessing = true
        errorMessage = nil
        quotaExhausted = false

        do {
            let content = try fileReader.readContent(at: fileURL)

            guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw FileProcessorError.emptyFile(fileURL.lastPathComponent)
            }

            conversation.fileContent = content

            let provider = configManager.selectedProvider
            let model = configManager.selectedModel

            let resolved = try resolveAPIKey(for: provider)

            let service = serviceFactory.service(for: provider)
            let response = try await service.sendRequest(
                action: action,
                content: content,
                model: model.modelID,
                apiKey: resolved.key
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

            // Record managed key usage
            if resolved.isManaged {
                subscriptionManager.recordManagedKeyAction()
            }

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
        quotaExhausted = false

        do {
            let provider = configManager.selectedProvider
            let model = configManager.selectedModel

            let resolved = try resolveAPIKey(for: provider)

            let contextPrompt = buildContextualPrompt(newUserPrompt: prompt)

            let service = serviceFactory.service(for: provider)
            let response = try await service.sendRequest(
                action: .freeform,
                content: contextPrompt,
                model: model.modelID,
                apiKey: resolved.key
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

            // Record managed key usage
            if resolved.isManaged {
                subscriptionManager.recordManagedKeyAction()
            }

        } catch {
            errorMessage = error.localizedDescription
            let errorMsg = ChatMessage(role: .system, text: "Error: \(error.localizedDescription)")
            conversation.addMessage(errorMsg)
        }

        isProcessing = false
    }

    // MARK: - Private: Custom Prompt Processing

    private func processCustomPrompt(fileURL: URL, customPrompt: CustomPrompt) async {
        isProcessing = true
        errorMessage = nil
        quotaExhausted = false

        do {
            let content = try fileReader.readContent(at: fileURL)

            guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
                throw FileProcessorError.emptyFile(fileURL.lastPathComponent)
            }

            conversation.fileContent = content

            let provider = configManager.selectedProvider
            let model = configManager.selectedModel

            let resolved = try resolveAPIKey(for: provider)

            let fullPrompt = customPrompt.buildPrompt(with: content)

            let service = serviceFactory.service(for: provider)
            let response = try await service.sendRequest(
                action: .freeform,
                content: fullPrompt,
                model: model.modelID,
                apiKey: resolved.key
            )

            let assistantMessage = ChatMessage(
                role: .assistant,
                text: response.text,
                tokensUsed: response.totalTokens,
                model: response.model
            )
            conversation.addMessage(assistantMessage)

            let result = ProcessingResult(
                action: .freeform,
                sourceFile: fileURL.lastPathComponent,
                outputFile: "chat",
                tokensUsed: response.totalTokens,
                model: response.model
            )
            usageRepository.recordResult(result)

            if resolved.isManaged {
                subscriptionManager.recordManagedKeyAction()
            }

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
