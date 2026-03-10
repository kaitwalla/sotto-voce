//
//  TextFormatter.swift
//  SottoVoce
//
//  Created by Kaitlyn Concilio on 3/7/26.
//

import Foundation

/// Formats transcribed text according to a TranscriptionProfile
public class TextFormatter {
    
    // MARK: - Properties
    
    private let profile: TranscriptionProfile
    
    // MARK: - Initialization
    
    public init(profile: TranscriptionProfile) {
        self.profile = profile
    }
    
    // MARK: - Formatting Methods
    
    /// Synchronously format text according to the profile
    /// - Parameter text: The raw text to format
    /// - Returns: The formatted text
    public func formatSync(_ text: String) -> String {
        var result = text
        
        // Apply custom dictionary replacements first (case-sensitive)
        result = applyCustomDictionary(to: result)
        
        // Apply text replacements
        result = applyTextReplacements(to: result)
        
        // Apply line break handling
        result = applyLineBreakHandling(to: result)
        
        // Apply capitalization
        result = applyCapitalization(to: result)
        
        // Apply code formatting if enabled
        if profile.enableCodeFormatting {
            result = applyCodeFormatting(to: result)
        }
        
        return result
    }
    
    /// Asynchronously format text according to the profile
    /// - Parameter text: The raw text to format
    /// - Returns: The formatted text
    public func format(_ text: String) async -> String {
        return formatSync(text)
    }
    
    // MARK: - Private Methods
    
    private func applyCapitalization(to text: String) -> String {
        switch profile.capitalization {
        case .none:
            return text
            
        case .lowercase:
            return text.lowercased()
            
        case .uppercase:
            return text.uppercased()
            
        case .titleCase:
            return text.capitalized
            
        case .sentences:
            return capitalizeSentences(text)
        }
    }
    
    private func capitalizeSentences(_ text: String) -> String {
        var result = ""
        var capitalizeNext = true
        
        for char in text {
            if capitalizeNext && char.isLetter {
                result.append(char.uppercased())
                capitalizeNext = false
            } else {
                result.append(char)
                
                // Check if this is a sentence-ending punctuation
                if char == "." || char == "!" || char == "?" {
                    capitalizeNext = true
                }
            }
        }
        
        return result
    }
    
    private func applyCustomDictionary(to text: String) -> String {
        var result = text
        
        for word in profile.customDictionary {
            // Case-insensitive search, case-sensitive replacement
            let pattern = "\\b\(NSRegularExpression.escapedPattern(for: word))\\b"
            if let regex = try? NSRegularExpression(pattern: pattern, options: [.caseInsensitive]) {
                let range = NSRange(result.startIndex..., in: result)
                result = regex.stringByReplacingMatches(
                    in: result,
                    options: [],
                    range: range,
                    withTemplate: word
                )
            }
        }
        
        return result
    }
    
    private func applyTextReplacements(to text: String) -> String {
        var result = text
        
        for replacement in profile.textReplacements {
            if replacement.isEnabled {
                result = replacement.apply(to: result)
            }
        }
        
        return result
    }
    
    private func applyLineBreakHandling(to text: String) -> String {
        switch profile.lineBreakHandling {
        case .preserve:
            return text
            
        case .remove:
            return text.replacingOccurrences(of: "\n", with: " ")
                       .replacingOccurrences(of: "  ", with: " ") // Clean up double spaces
            
        case .paragraph:
            // Replace single newlines with spaces, preserve double newlines as paragraphs
            return text.replacingOccurrences(of: "\n\n", with: "<!PARAGRAPH!>")
                       .replacingOccurrences(of: "\n", with: " ")
                       .replacingOccurrences(of: "<!PARAGRAPH!>", with: "\n\n")
        }
    }
    
    private func applyCodeFormatting(to text: String) -> String {
        // Simple code formatting - preserve backtick-wrapped code and common keywords
        // In a real implementation, this could be much more sophisticated
        return text
    }
}
