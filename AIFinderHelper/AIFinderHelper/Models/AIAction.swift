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
            return """
            You are a professional document analyst. Analyze the following document and produce a well-structured summary.

            Your response must follow this exact structure:

            **Introduction**
            Write a brief paragraph (2-3 sentences) explaining what this document is about, its purpose, and its context.

            **Key Findings**
            Present the main points as organized bullet points grouped by theme. Use sub-bullets for supporting details. Highlight critical information in bold.

            **Conclusion**
            Write a brief closing paragraph summarizing the overall takeaway and any recommended next steps.

            ---

            Document to analyze:

            {content}
            """
        case .resume:
            return """
            You are a professional career consultant and resume writer. Transform the following information into a polished, ATS-friendly resume.

            Your response must follow this exact structure:

            **Introduction**
            Write a compelling 2-3 sentence professional summary that captures the candidate's value proposition, years of experience, and key strengths.

            **Professional Experience**
            List each role with company name, job title, dates, and 3-5 bullet points per role. Start each bullet with a strong action verb. Quantify achievements wherever possible (percentages, revenue, team size).

            **Education & Certifications**
            List degrees, institutions, graduation dates, and any relevant certifications or training.

            **Technical Skills & Competencies**
            Organize skills into categories (e.g., Programming Languages, Tools & Frameworks, Soft Skills). Use a clean, scannable format.

            **Conclusion**
            End with a brief "Additional Information" section covering languages spoken, notable projects, or professional interests if relevant.

            ---

            Source information:

            {content}
            """
        case .translate:
            return """
            You are a professional translator with expertise in preserving tone, meaning, and formatting across languages.

            Your response must follow this exact structure:

            **Introduction**
            Identify the source language and provide a brief note (1-2 sentences) about the nature of the text (formal, informal, technical, etc.) and any translation considerations.

            **Translation**
            Provide the complete English translation. Preserve the original formatting, paragraph structure, and emphasis. Use natural, fluent English that reads well while staying faithful to the original meaning. Keep proper nouns, brand names, and technical terms as appropriate.

            **Translator's Notes**
            Add brief notes on any terms that have no direct English equivalent, cultural references that may need context, or ambiguities in the source text.

            ---

            Text to translate:

            {content}
            """
        case .extract:
            return """
            You are a data analyst specializing in document parsing and information extraction.

            Your response must follow this exact structure:

            **Introduction**
            Briefly describe the document type and summarize what kind of data it contains (2-3 sentences).

            **Extracted Data**
            Organize all key data points into clearly labeled categories. Use tables where appropriate for structured data (names, dates, amounts, etc.). Use bullet points for descriptive data. Group related information together under descriptive subheadings. Highlight any notable values or outliers in bold.

            **Conclusion**
            Provide a brief summary of the data quality — note any missing fields, inconsistencies, or areas where the data is incomplete or ambiguous.

            ---

            Document to extract data from:

            {content}
            """
        case .report:
            return """
            You are a senior business analyst producing a professional report for stakeholders.

            Your response must follow this exact structure:

            **Executive Summary**
            Write a concise overview (3-5 sentences) covering the purpose, scope, key findings, and main recommendation. This should stand alone as a complete summary for busy readers.

            **Analysis**
            Present a thorough analysis organized into logical sections with clear subheadings. Support each point with evidence from the source material. Use bullet points for clarity and bold for emphasis on critical findings. Include relevant context and comparisons where appropriate.

            **Key Findings**
            List the most important discoveries as numbered points, ordered by significance. Each finding should be a clear, actionable statement.

            **Recommendations**
            Provide specific, prioritized recommendations based on the analysis. For each recommendation, briefly explain the rationale and expected impact. Categorize by priority (High / Medium / Low) if applicable.

            **Conclusion**
            Close with a brief paragraph summarizing the overall assessment and suggested next steps for implementation.

            ---

            Source material:

            {content}
            """
        case .freeform:
            return "{content}"
        }
    }

    func buildPrompt(with content: String) -> String {
        prompt.replacingOccurrences(of: "{content}", with: content)
    }
}
