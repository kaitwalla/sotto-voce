import Foundation

/// Formats transcribed text according to a TranscriptionProfile
public class TextFormatter {
    private let profile: TranscriptionProfile

    public init(profile: TranscriptionProfile) {
        self.profile = profile
    }

    /// Format text according to the profile settings
    /// - Parameter text: The raw transcribed text
    /// - Returns: Formatted text
    /// - Note: The profile's `prompt` field is currently stored for future use
    ///         (e.g., AI-based post-processing, additional context for transcription engine)
    ///         but is not yet used in the formatting pipeline.
    public func format(_ text: String) -> String {
        var result = text

        // Step 1: Apply text replacements
        result = applyTextReplacements(result)

        // Step 2: Apply custom dictionary
        result = applyCustomDictionary(result)

        // Step 3: Handle line breaks
        result = applyLineBreakHandling(result)

        // Step 4: Apply capitalization
        result = applyCapitalization(result)

        // Step 5: Apply code formatting (if enabled)
        if profile.codeFormatting {
            result = applyCodeFormatting(result)
        }

        return result
    }

    // MARK: - Private Methods

    private func applyTextReplacements(_ text: String) -> String {
        var result = text

        for replacement in profile.textReplacements {
            if replacement.isRegex {
                // Apply regex replacement
                if let regex = try? NSRegularExpression(pattern: replacement.pattern, options: []) {
                    let range = NSRange(result.startIndex..., in: result)
                    result = regex.stringByReplacingMatches(
                        in: result,
                        options: [],
                        range: range,
                        withTemplate: replacement.replacement
                    )
                }
            } else {
                // Apply simple string replacement
                result = result.replacingOccurrences(of: replacement.pattern, with: replacement.replacement)
            }
        }

        return result
    }

    private func applyCustomDictionary(_ text: String) -> String {
        let result = text

        // customWords is just an array of strings to preserve/recognize
        // For now, just return the text as-is
        // In a real implementation, you might use this to prevent
        // auto-correction of specific technical terms

        return result
    }

    private func applyLineBreakHandling(_ text: String) -> String {
        switch profile.lineBreakStyle {
        case .preserve:
            return text
        case .remove:
            return text.replacingOccurrences(of: "\n", with: " ")
        case .paragraph:
            // Replace multiple consecutive line breaks with double line break
            let result = text.replacingOccurrences(of: "\n\n+", with: "\n\n", options: .regularExpression)
            // Replace single line breaks within paragraphs with spaces
            return result
        }
    }

    private func applyCapitalization(_ text: String) -> String {
        switch profile.capitalizationStyle {
        case .none:
            return text
        case .lowercase:
            return text.lowercased()
        case .uppercase:
            return text.uppercased()
        case .sentences:
            return capitalizeSentences(text)
        case .allWords:
            return text.capitalized
        }
    }

    private func capitalizeSentences(_ text: String) -> String {
        var result = ""
        var shouldCapitalize = true

        for char in text {
            if shouldCapitalize && char.isLetter {
                result.append(char.uppercased())
                shouldCapitalize = false
            } else {
                result.append(char)
            }

            // Check for sentence endings
            if char == "." || char == "?" || char == "!" {
                shouldCapitalize = true
            }
        }

        return result
    }

    private func applyCodeFormatting(_ text: String) -> String {
        // This is a simple implementation that could be enhanced
        // For now, we'll just preserve the text as-is when code formatting is enabled
        // In a real implementation, you might want to:
        // - Detect code blocks and wrap them in backticks
        // - Preserve whitespace in code
        // - Detect common keywords and apply formatting
        return text
    }
}
