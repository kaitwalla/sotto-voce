//
//  TextReplacement.swift
//  SottoVoce
//
//  Created by Kaitlyn Concilio on 3/7/26.
//

import Foundation

/// Represents a text replacement rule that can be applied during transcription
public struct TextReplacement: Codable, Equatable, Identifiable {
    
    // MARK: - Properties
    
    public let id: UUID
    public let pattern: String
    public let replacement: String
    public let isRegex: Bool
    public let isEnabled: Bool
    
    // MARK: - Initialization
    
    public init(
        id: UUID = UUID(),
        pattern: String,
        replacement: String,
        isRegex: Bool,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.pattern = pattern
        self.replacement = replacement
        self.isRegex = isRegex
        self.isEnabled = isEnabled
    }
    
    // MARK: - Validation
    
    /// Validates that the replacement is properly configured
    public var isValid: Bool {
        // Pattern cannot be empty
        guard !pattern.isEmpty else { return false }
        
        // If it's a regex, validate the pattern
        if isRegex {
            do {
                _ = try NSRegularExpression(pattern: pattern, options: [])
                return true
            } catch {
                return false
            }
        }
        
        return true
    }
    
    // MARK: - Application
    
    /// Apply this replacement to the given text
    /// - Parameter text: The text to transform
    /// - Returns: The transformed text
    public func apply(to text: String) -> String {
        guard isValid else { return text }
        
        if isRegex {
            guard let regex = try? NSRegularExpression(pattern: pattern, options: []) else {
                return text
            }
            let range = NSRange(text.startIndex..., in: text)
            return regex.stringByReplacingMatches(
                in: text,
                options: [],
                range: range,
                withTemplate: replacement
            )
        } else {
            // Simple string replacement
            return text.replacingOccurrences(of: pattern, with: replacement)
        }
    }
}
