import Foundation

enum AIAction: String, CaseIterable, Identifiable, Codable {
    case summarize
    case resume
    case translate
    case extract
    case report
    case freeform

    /// Actions shown in the Finder context menu (excludes freeform)
    static var finderActions: [AIAction] {
        [.summarize, .resume, .translate, .extract, .report]
    }

    var id: String { rawValue }

    var title: String {
        switch self {
        case .summarize: return "Summarize Document"
        case .resume: return "Make Resume"
        case .translate: return "Translate to English"
        case .extract: return "Extract Data"
        case .report: return "Create Report"
        case .freeform: return "Follow-up"
        }
    }

    var icon: String {
        switch self {
        case .summarize: return "📝"
        case .resume: return "📄"
        case .translate: return "🌍"
        case .extract: return "📊"
        case .report: return "📋"
        case .freeform: return "💬"
        }
    }

    var prompt: String {
        switch self {
        case .summarize:
            return "Summarize this document in clear bullet points, highlighting the most important information:\n\n{content}"
        case .resume:
            return "Create a professional resume from this information. Format with clear sections: Summary, Experience, Education, Skills:\n\n{content}"
        case .translate:
            return "Translate the following text to English. Preserve formatting and maintain the original meaning:\n\n{content}"
        case .extract:
            return "Extract and organize the key data points from this document in a structured format:\n\n{content}"
        case .report:
            return "Create a professional report from this information with: 1) Executive Summary, 2) Main Analysis, 3) Key Findings, 4) Recommendations:\n\n{content}"
        case .freeform:
            return "{content}"
        }
    }

    func buildPrompt(with content: String) -> String {
        prompt.replacingOccurrences(of: "{content}", with: content)
    }
}
