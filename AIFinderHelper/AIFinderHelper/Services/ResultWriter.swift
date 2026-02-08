import Foundation

// MARK: - Protocol

/// Writes AI processing results to disk — SRP: only output file creation
protocol ResultWriting {
    func saveResult(text: String, action: AIAction, sourceFileName: String, providerName: String, modelName: String) throws -> URL
}

// MARK: - Implementation

final class ResultWriter: ResultWriting {

    func saveResult(
        text: String,
        action: AIAction,
        sourceFileName: String,
        providerName: String,
        modelName: String
    ) throws -> URL {
        let outputDir = AppConfig.outputURL
        try FileManager.default.createDirectory(at: outputDir, withIntermediateDirectories: true)

        let timestamp = DateFormatter.fileTimestamp.string(from: Date())
        let safeName = sourceFileName
            .replacingOccurrences(of: ".", with: "_")
            .prefix(30)
        let fileName = "\(action.rawValue)_\(safeName)_\(timestamp).md"
        let outputURL = outputDir.appendingPathComponent(fileName)

        let header = """
        # \(action.title)
        **Source:** \(sourceFileName)
        **Date:** \(DateFormatter.display.string(from: Date()))
        **Provider:** \(providerName)
        **Model:** \(modelName)

        ---

        """

        let fullContent = header + text
        try fullContent.write(to: outputURL, atomically: true, encoding: .utf8)

        return outputURL
    }
}
