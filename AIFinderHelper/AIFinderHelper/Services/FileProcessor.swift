import Foundation
import AppKit
import UserNotifications

/// Orchestrates file processing: reads file → calls AI → saves result → notifies.
/// Dependencies are injected via protocols (DIP). Each concern is handled by a focused component (SRP).
final class FileProcessor {
    static let shared = FileProcessor()

    private let fileReader: FileReading
    private let resultWriter: ResultWriting
    private let serviceFactory: AIServiceResolving
    private let keychain: APIKeyManaging
    private let configManager: ConfigManager
    private let usageRepository: UsageTracking

    /// Default initializer using shared singletons (for production)
    private convenience init() {
        self.init(
            fileReader: FileReader(),
            resultWriter: ResultWriter(),
            serviceFactory: AIServiceFactory.shared,
            keychain: KeychainManager.shared,
            configManager: ConfigManager.shared,
            usageRepository: UsageRepository.shared
        )
    }

    /// Initializer with full dependency injection (for testing or custom setups)
    init(
        fileReader: FileReading,
        resultWriter: ResultWriting,
        serviceFactory: AIServiceResolving,
        keychain: APIKeyManaging,
        configManager: ConfigManager,
        usageRepository: UsageTracking
    ) {
        self.fileReader = fileReader
        self.resultWriter = resultWriter
        self.serviceFactory = serviceFactory
        self.keychain = keychain
        self.configManager = configManager
        self.usageRepository = usageRepository
    }

    // MARK: - Processing

    func process(action: AIAction, fileURL: URL) async throws -> ProcessingResult {
        let content = try fileReader.readContent(at: fileURL)

        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw FileProcessorError.emptyFile(fileURL.lastPathComponent)
        }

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

        let outputURL = try resultWriter.saveResult(
            text: response.text,
            action: action,
            sourceFileName: fileURL.lastPathComponent,
            providerName: provider.displayName,
            modelName: model.displayName
        )

        let result = ProcessingResult(
            action: action,
            sourceFile: fileURL.lastPathComponent,
            outputFile: outputURL.lastPathComponent,
            tokensUsed: response.totalTokens,
            model: response.model
        )

        usageRepository.recordResult(result)
        await openAndNotify(outputURL: outputURL, action: action)

        return result
    }

    // MARK: - Post-Processing

    @MainActor
    private func openAndNotify(outputURL: URL, action: AIAction) {
        NSWorkspace.shared.open(outputURL)

        let notification = UNMutableNotificationContent()
        notification.title = "AI Finder Helper"
        notification.body = "\(action.title) complete!"
        notification.sound = .default

        let request = UNNotificationRequest(
            identifier: UUID().uuidString,
            content: notification,
            trigger: nil
        )
        UNUserNotificationCenter.current().add(request)
    }
}

// MARK: - Errors

enum FileProcessorError: Error, LocalizedError {
    case unsupportedFileType(String)
    case cannotReadFile(String)
    case emptyFile(String)

    var errorDescription: String? {
        switch self {
        case .unsupportedFileType(let ext):
            return "Unsupported file type: .\(ext)"
        case .cannotReadFile(let name):
            return "Cannot read file: \(name)"
        case .emptyFile(let name):
            return "File is empty: \(name)"
        }
    }
}

// MARK: - DateFormatter

extension DateFormatter {
    static let fileTimestamp: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "yyyyMMdd_HHmmss"
        return f
    }()

    static let display: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .short
        return f
    }()
}
