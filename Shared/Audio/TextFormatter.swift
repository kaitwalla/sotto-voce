import Foundation

/// Formats transcribed text according to a TranscriptionProfile
public class TextFormatter {
    private let profile: TranscriptionProfile
    private var aiProcessor: Any? // Type-erased to avoid availability issues

    public init(profile: TranscriptionProfile) {
        self.profile = profile

        // Initialize AI processor if available
        if #available(iOS 26.0, macOS 15.0, *) {
            self.aiProcessor = AITextProcessor()
        }
    }

    /// Format text according to the profile settings
    /// - Parameter text: The raw transcribed text
    /// - Returns: Formatted text
    /// - Note: If the profile has a custom prompt and Foundation Models is available (iOS 26+),
    ///         the text will be processed using AI. Otherwise, rule-based formatting is applied.
    public func format(_ text: String) async -> String {
        // If we have a custom prompt and AI is available, use AI processing
        if let prompt = profile.prompt, !prompt.isEmpty {
            print("📝 TextFormatter: Custom prompt detected: '\(prompt.prefix(50))...'")
            if #available(iOS 26.0, macOS 15.0, *) {
                print("✨ TextFormatter: iOS 26+ detected, attempting AI processing")
                if let aiResult = await formatWithAI(text, prompt: prompt) {
                    print("✅ TextFormatter: AI processing successful")
                    return aiResult
                }
                print("⚠️ TextFormatter: AI processing failed, falling back to rules")
            } else {
                print("⚠️ TextFormatter: iOS < 26, skipping AI processing")
            }
            // Fall through to rule-based formatting if AI fails or not available
        } else {
            print("📝 TextFormatter: No custom prompt, using rule-based formatting")
        }

        // Otherwise use rule-based formatting
        return formatWithRules(text)
    }

    /// Synchronous version of format for backward compatibility
    /// - Parameter text: The raw transcribed text
    /// - Returns: Formatted text using rule-based formatting only
    /// - Note: This version does not use AI processing. Use `format(_:)` async version for AI support.
    public func formatSync(_ text: String) -> String {
        return formatWithRules(text)
    }

    // MARK: - AI Processing

    /// Format text using AI with custom prompt (iOS 26+ only)
    @available(iOS 26.0, macOS 15.0, *)
    private func formatWithAI(_ text: String, prompt: String) async -> String? {
        guard let processor = aiProcessor as? AITextProcessor else {
            return nil
        }

        do {
            let processedText = try await processor.processText(text, withPrompt: prompt)
            return processedText
        } catch {
            // Log error but don't crash - fall back to rule-based formatting
            print("AI text processing failed: \(error.localizedDescription)")
            return nil
        }
    }

    // MARK: - Rule-Based Formatting

    /// Format text using rule-based transformations
    private func formatWithRules(_ text: String) -> String {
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
