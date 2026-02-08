import Foundation
import PDFKit

// MARK: - Protocol

/// Reads file contents from a URL — SRP: only file I/O, no AI logic
protocol FileReading {
    func readContent(at url: URL) throws -> String
}

// MARK: - Implementation

final class FileReader: FileReading {

    func readContent(at url: URL) throws -> String {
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

    // MARK: - PDF

    private func readPDF(at url: URL) throws -> String {
        // Try PDFKit first (most reliable, works well under sandbox)
        if let document = PDFDocument(url: url),
           let text = document.string,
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
}
