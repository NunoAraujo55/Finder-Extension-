import Foundation
import AppKit
import PDFKit
import UserNotifications

final class FileProcessor {
    static let shared = FileProcessor()

    private let claudeService = ClaudeAPIService.shared
    private let geminiService = GeminiAPIService.shared
    private let configManager = ConfigManager.shared

    private init() {}

    /// Returns the correct AI service for the currently selected provider
    private var currentService: AIServiceProtocol {
        switch configManager.selectedProvider {
        case .claude: return claudeService
        case .gemini: return geminiService
        }
    }

    // MARK: - File Reading

    func readFileContent(at url: URL) throws -> String {
        let ext = url.pathExtension.lowercased()

        switch ext {
        case "txt", "md", "markdown", "csv", "json", "xml", "html", "htm",
             "swift", "py", "js", "ts", "java", "c", "cpp", "h", "rb", "go",
             "rs", "sh", "yaml", "yml", "toml", "ini", "cfg", "log":
            return try String(contentsOf: url, encoding: .utf8)

        case "rtf":
            let data = try Data(contentsOf: url)
            let attributed = try NSAttributedString(
                data: data,
                options: [.documentType: NSAttributedString.DocumentType.rtf],
                documentAttributes: nil
            )
            return attributed.string

        case "pdf":
            return try readPDF(at: url)

        default:
            // Try reading as UTF-8 text
            if let content = try? String(contentsOf: url, encoding: .utf8), !content.isEmpty {
                return content
            }
            throw FileProcessorError.unsupportedFileType(ext)
        }
    }

    private func readPDF(at url: URL) throws -> String {
        // Try PDFKit first (most reliable, works well under sandbox)
        if let text = PDFKitWrapper.extractText(from: url),
           !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return text
        }

        // Fallback: CGPDFDocument for page metadata
        guard let pdf = CGPDFDocument(url as CFURL) else {
            throw FileProcessorError.cannotReadFile(url.lastPathComponent)
        }

        var text = ""
        let pageCount = pdf.numberOfPages

        for i in 1...pageCount {
            guard let page = pdf.page(at: i) else { continue }
            let pageRect = page.getBoxRect(.mediaBox)
            text += "[Page \(i) - \(Int(pageRect.width))x\(Int(pageRect.height))]\n"
        }

        if text.isEmpty {
            throw FileProcessorError.cannotReadFile(url.lastPathComponent)
        }
        return text
    }

    // MARK: - Processing

    func process(action: AIAction, fileURL: URL) async throws -> ProcessingResult {
        let content = try readFileContent(at: fileURL)

        guard !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw FileProcessorError.emptyFile(fileURL.lastPathComponent)
        }

        // Get API key for the current provider
        guard let apiKey = configManager.getAPIKey() else {
            throw AIServiceError.noAPIKey(provider: configManager.selectedProvider)
        }

        let modelID = configManager.currentModelID
        let response = try await currentService.sendRequest(
            action: action,
            content: content,
            model: modelID,
            apiKey: apiKey
        )

        let outputURL = try saveResult(
            text: response.text,
            action: action,
            sourceFileName: fileURL.lastPathComponent
        )

        let result = ProcessingResult(
            action: action,
            sourceFile: fileURL.lastPathComponent,
            outputFile: outputURL.lastPathComponent,
            tokensUsed: response.totalTokens,
            model: response.model
        )

        configManager.recordResult(result)
        await openAndNotify(outputURL: outputURL, action: action)

        return result
    }

    // MARK: - Output

    private func saveResult(text: String, action: AIAction, sourceFileName: String) throws -> URL {
        let outputDir = AppConfig.outputURL
        try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let timestamp = DateFormatter.fileTimestamp.string(from: Date())
        let safeName = sourceFileName
            .replacingOccurrences(of: ".", with: "_")
            .prefix(30)
        let fileName = "\(action.rawValue)_\(safeName)_\(timestamp).md"
        let outputURL = outputDir.appendingPathComponent(fileName)

        let providerLabel = configManager.selectedProvider.displayName
        let modelLabel = configManager.currentModelDisplayName

        let header = """
        # \(action.title)
        **Source:** \(sourceFileName)
        **Date:** \(DateFormatter.display.string(from: Date()))
        **Provider:** \(providerLabel)
        **Model:** \(modelLabel)

        ---

        """

        let fullContent = header + text
        try fullContent.write(to: outputURL, atomically: true, encoding: .utf8)

        return outputURL
    }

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

// MARK: - PDFKit Wrapper

enum PDFKitWrapper {
    static func extractText(from url: URL) -> String? {
        guard let document = PDFDocument(url: url) else { return nil }
        return document.string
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
