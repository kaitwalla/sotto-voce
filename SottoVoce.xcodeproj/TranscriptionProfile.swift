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
        case sentences = "sentences"
        case lowercase = "lowercase"
        case uppercase = "uppercase"
        case titleCase = "titleCase"
        case none = "none"
    }
    
    public enum PunctuationStyle: String, Codable, CaseIterable {
        case none = "none"
        case standard = "standard"
        case minimal = "minimal"
    }
    
    public enum LineBreakHandling: String, Codable, CaseIterable {
        case preserve = "preserve"
        case paragraph = "paragraph"
        case remove = "remove"
    }
    
    // MARK: - Properties
    
    public let id: UUID
    public var name: String
    public var capitalization: CapitalizationStyle
    public var punctuationStyle: PunctuationStyle
    public var lineBreakHandling: LineBreakHandling
    public var enableCodeFormatting: Bool
    public var customDictionary: [String]
    public var textReplacements: [TextReplacement]
    
    // MARK: - Backwards Compatibility
    
    /// Alias for `capitalization` - for backwards compatibility
    public var capitalizationStyle: CapitalizationStyle {
        get { capitalization }
        set { capitalization = newValue }
    }
    
    /// Alias for `lineBreakHandling` - for backwards compatibility
    public var lineBreakStyle: LineBreakHandling {
        get { lineBreakHandling }
        set { lineBreakHandling = newValue }
    }
    
    /// Alias for `enableCodeFormatting` - for backwards compatibility
    public var codeFormatting: Bool {
        get { enableCodeFormatting }
        set { enableCodeFormatting = newValue }
    }
    
    /// Alias for `customDictionary` - for backwards compatibility
    public var customWords: [String] {
        get { customDictionary }
        set { customDictionary = newValue }
    }
    
    // MARK: - Initialization
    
    public init(
        id: UUID = UUID(),
        name: String,
        capitalization: CapitalizationStyle = .sentences,
        punctuationStyle: PunctuationStyle = .standard,
        lineBreakHandling: LineBreakHandling = .preserve,
        enableCodeFormatting: Bool = false,
        customDictionary: [String] = [],
        textReplacements: [TextReplacement] = []
    ) {
        self.id = id
        self.name = name
        self.capitalization = capitalization
        self.punctuationStyle = punctuationStyle
        self.lineBreakHandling = lineBreakHandling
        self.enableCodeFormatting = enableCodeFormatting
        self.customDictionary = customDictionary
        self.textReplacements = textReplacements
    }
    
    // MARK: - Default Profile
    
    public static var defaultProfile: TranscriptionProfile {
        TranscriptionProfile(
            name: "Default",
            capitalization: .sentences,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [],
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
