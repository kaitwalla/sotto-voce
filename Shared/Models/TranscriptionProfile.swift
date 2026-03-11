import Foundation

/// Represents different capitalization styles for transcribed text
public enum CapitalizationStyle: String, Codable, CaseIterable {
    case none           // No automatic capitalization
    case sentences      // Capitalize first word of sentences
    case allWords       // Capitalize first letter of each word
    case lowercase      // Force all lowercase
    case uppercase      // Force all uppercase
}

/// Represents different punctuation handling styles
public enum PunctuationStyle: String, Codable, CaseIterable {
    case none           // No automatic punctuation
    case standard       // Standard punctuation (periods, commas, etc.)
    case minimal        // Only essential punctuation
}

/// Represents how line breaks should be handled
public enum LineBreakStyle: String, Codable, CaseIterable {
    case preserve       // Keep line breaks as transcribed
    case remove         // Remove all line breaks
    case paragraph      // Convert double line breaks to paragraphs
}

/// A profile that defines how transcribed text should be formatted
public struct TranscriptionProfile: Codable, Identifiable, Equatable {
    public var id: UUID
    public var name: String
    public var capitalizationStyle: CapitalizationStyle
    public var punctuationStyle: PunctuationStyle
    public var lineBreakStyle: LineBreakStyle
    public var codeFormatting: Bool
    public var customWords: [String]
    public var textReplacements: [TextReplacement]
    public var prompt: String?  // Optional free-text prompt for additional context
    public var aiConfig: AIProviderConfig  // AI provider configuration

    // Make properties mutable for import functionality
    internal mutating func updateId(_ newId: UUID) {
        self.id = newId
    }

    internal mutating func updateName(_ newName: String) {
        self.name = newName
    }

    /// Initializes a new transcription profile
    public init(
        id: UUID = UUID(),
        name: String,
        capitalizationStyle: CapitalizationStyle = .sentences,
        punctuationStyle: PunctuationStyle = .standard,
        lineBreakStyle: LineBreakStyle = .preserve,
        codeFormatting: Bool = false,
        customWords: [String] = [],
        textReplacements: [TextReplacement] = [],
        prompt: String? = nil,
        aiConfig: AIProviderConfig = AIProviderConfig()
    ) {
        self.id = id
        self.name = name
        self.capitalizationStyle = capitalizationStyle
        self.punctuationStyle = punctuationStyle
        self.lineBreakStyle = lineBreakStyle
        self.codeFormatting = codeFormatting
        self.customWords = customWords
        self.textReplacements = textReplacements
        self.prompt = prompt
        self.aiConfig = aiConfig
    }

    /// Returns the default transcription profile with a stable UUID
    public static let `default`: TranscriptionProfile = TranscriptionProfile(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000000")!,
        name: "Default",
        capitalizationStyle: .sentences,
        punctuationStyle: .standard,
        lineBreakStyle: .preserve,
        codeFormatting: false,
        customWords: [],
        textReplacements: [],
        prompt: nil
    )

    /// Code-focused profile template for developers
    public static let codeTemplate: TranscriptionProfile = TranscriptionProfile(
        name: "Code",
        capitalizationStyle: .none,
        punctuationStyle: .minimal,
        lineBreakStyle: .preserve,
        codeFormatting: true,
        customWords: ["func", "var", "let", "struct", "class", "enum", "protocol", "extension", "API", "SDK", "JSON", "HTTP", "iOS", "macOS"],
        textReplacements: [
            TextReplacement(pattern: "function", replacement: "func"),
            TextReplacement(pattern: "variable", replacement: "var"),
            TextReplacement(pattern: "constant", replacement: "let")
        ],
        prompt: """
        Format as code/technical content. Use proper technical terminology and code-style formatting.
        Preserve technical terms like API names, variable names, and programming keywords exactly as spoken.
        Use minimal punctuation appropriate for code comments or documentation.
        """
    )

    /// Email-focused profile template for professional communication
    public static let emailTemplate: TranscriptionProfile = TranscriptionProfile(
        name: "Email",
        capitalizationStyle: .sentences,
        punctuationStyle: .standard,
        lineBreakStyle: .paragraph,
        codeFormatting: false,
        customWords: [],
        textReplacements: [
            TextReplacement(pattern: "btw", replacement: "by the way"),
            TextReplacement(pattern: "fyi", replacement: "for your information"),
            TextReplacement(pattern: "asap", replacement: "as soon as possible"),
            TextReplacement(pattern: "pls", replacement: "please"),
            TextReplacement(pattern: "thx", replacement: "thank you")
        ],
        prompt: "Professional tone for business communication"
    )

    /// Casual profile template for informal messages
    public static let casualTemplate: TranscriptionProfile = TranscriptionProfile(
        name: "Casual",
        capitalizationStyle: .lowercase,
        punctuationStyle: .minimal,
        lineBreakStyle: .remove,
        codeFormatting: false,
        customWords: [],
        textReplacements: [],
        prompt: "Informal, relaxed tone"
    )

    /// Bullet list profile template for organizing thoughts
    public static let bulletListTemplate: TranscriptionProfile = TranscriptionProfile(
        name: "Bullet List",
        capitalizationStyle: .sentences,
        punctuationStyle: .minimal,
        lineBreakStyle: .preserve,
        codeFormatting: false,
        customWords: [],
        textReplacements: [
            TextReplacement(pattern: "^(.)", replacement: "• $1", isRegex: true),  // First bullet
            TextReplacement(pattern: "\\. ", replacement: "\n• ", isRegex: true),
            TextReplacement(pattern: "\\? ", replacement: "\n• ", isRegex: true),
            TextReplacement(pattern: "! ", replacement: "\n• ", isRegex: true)
        ],
        prompt: """
        Format as a bullet list. Each distinct idea, step, or action becomes a separate bullet point.
        Use hierarchy and indentation where appropriate for sub-items.
        Identify natural breaks in the content based on meaning and context, not specific keywords.
        Return only the formatted bullet points without any additional commentary.
        """
    )

    /// Task list profile template for shopping lists, to-dos, and items
    public static let taskListTemplate: TranscriptionProfile = TranscriptionProfile(
        name: "Task List",
        capitalizationStyle: .sentences,
        punctuationStyle: .minimal,
        lineBreakStyle: .preserve,
        codeFormatting: false,
        customWords: [],
        textReplacements: [],
        prompt: """
        Format as a task or item list. Each item becomes a separate checkbox/bullet point.

        Rules:
        - Split comma-separated items into individual lines (e.g., "apples, bananas, milk" → 3 items)
        - Split items connected by "and" into separate lines
        - If there's a category/label (like "grocery list:" or "to-do:"), keep it as a header or prefix
        - Each item should start with a checkbox: [ ]
        - Keep items concise and actionable

        Return only the formatted checklist without any additional commentary.
        """
    )

    /// All available profile templates
    public static let templates: [TranscriptionProfile] = [
        codeTemplate,
        emailTemplate,
        casualTemplate,
        bulletListTemplate,
        taskListTemplate
    ]

    /// Validates that the profile has valid data
    public var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        textReplacements.allSatisfy { $0.isValid }
    }
}
