//
//  TranscriptionProfile.swift
//  SottoVoce
//
//  Created by Kaitlyn Concilio on 3/7/26.
//

import Foundation

/// Defines how transcribed text should be formatted and processed
public struct TranscriptionProfile: Codable, Identifiable, Equatable {
    
    // MARK: - Types
    
    public enum CapitalizationStyle: String, Codable, CaseIterable {
        case none = "none"
        case sentences = "sentences"
        case words = "words"
        case allCaps = "allCaps"
    }
    
    public enum PunctuationStyle: String, Codable, CaseIterable {
        case none = "none"
        case standard = "standard"
        case minimal = "minimal"
    }
    
    public enum LineBreakStyle: String, Codable, CaseIterable {
        case preserve = "preserve"
        case paragraph = "paragraph"
        case remove = "remove"
    }
    
    // MARK: - Properties
    
    public let id: UUID
    public var name: String
    public var capitalizationStyle: CapitalizationStyle
    public var punctuationStyle: PunctuationStyle
    public var lineBreakStyle: LineBreakStyle
    public var codeFormatting: Bool
    public var customWords: [String]
    public var textReplacements: [TextReplacement]
    
    // MARK: - Initialization
    
    public init(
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
    
    // MARK: - Default Profile
    
    public static var `default`: TranscriptionProfile {
        TranscriptionProfile(
            name: "Default",
            capitalizationStyle: .sentences,
            punctuationStyle: .standard,
            lineBreakStyle: .preserve,
            codeFormatting: false,
            customWords: [],
            textReplacements: []
        )
    }
    
    // MARK: - Validation
    
    /// Checks if the profile is valid
    public var isValid: Bool {
        // Name must not be empty or whitespace-only
        return !name.trimmingCharacters(in: .whitespaces).isEmpty
    }
}
