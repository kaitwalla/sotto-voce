import Foundation

/// Represents different capitalization styles for transcribed text
enum CapitalizationStyle: String, Codable, CaseIterable {
    case none           // No automatic capitalization
    case sentences      // Capitalize first word of sentences
    case allWords       // Capitalize first letter of each word
    case lowercase      // Force all lowercase
    case uppercase      // Force all uppercase
}

/// Represents different punctuation handling styles
enum PunctuationStyle: String, Codable, CaseIterable {
    case none           // No automatic punctuation
    case standard       // Standard punctuation (periods, commas, etc.)
    case minimal        // Only essential punctuation
}

/// Represents how line breaks should be handled
enum LineBreakStyle: String, Codable, CaseIterable {
    case preserve       // Keep line breaks as transcribed
    case remove         // Remove all line breaks
    case paragraph      // Convert double line breaks to paragraphs
}

/// A profile that defines how transcribed text should be formatted
struct TranscriptionProfile: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var capitalizationStyle: CapitalizationStyle
    var punctuationStyle: PunctuationStyle
    var lineBreakStyle: LineBreakStyle
    var codeFormatting: Bool
    var customWords: [String]
    var textReplacements: [TextReplacement]

    /// Initializes a new transcription profile
    init(
        id: UUID = UUID(),
        name: String,
        capitalizationStyle: CapitalizationStyle = .sentences,
        punctuationStyle: PunctuationStyle = .standard,
        lineBreakStyle: LineBreakStyle = .preserve,
        codeFormatting: Bool = false,
        customWords: [String] = [],
        textReplacements: [TextReplacement] = []
    ) {
        self.id = id
        self.name = name
        self.capitalizationStyle = capitalizationStyle
        self.punctuationStyle = punctuationStyle
        self.lineBreakStyle = lineBreakStyle
        self.codeFormatting = codeFormatting
        self.customWords = customWords
        self.textReplacements = textReplacements
    }

    /// Returns the default transcription profile with a stable UUID
    static let `default`: TranscriptionProfile = TranscriptionProfile(
        id: UUID(uuidString: "00000000-0000-0000-0000-000000000000")!,
        name: "Default",
        capitalizationStyle: .sentences,
        punctuationStyle: .standard,
        lineBreakStyle: .preserve,
        codeFormatting: false,
        customWords: [],
        textReplacements: []
    )

    /// Validates that the profile has valid data
    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        textReplacements.allSatisfy { $0.isValid }
    }
}
