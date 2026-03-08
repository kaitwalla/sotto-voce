import Foundation

/// Represents a text replacement rule
public struct TextReplacement: Codable, Identifiable, Equatable {
    public var id: UUID
    public var pattern: String
    public var replacement: String
    public var isRegex: Bool

    public init(
        id: UUID = UUID(),
        pattern: String,
        replacement: String,
        isRegex: Bool = false
    ) {
        self.id = id
        self.pattern = pattern
        self.replacement = replacement
        self.isRegex = isRegex
    }

    /// Validates that the replacement rule is valid
    public var isValid: Bool {
        // Pattern must not be empty (trim whitespace first)
        let trimmedPattern = pattern.trimmingCharacters(in: .whitespaces)
        guard !trimmedPattern.isEmpty else { return false }

        // If it's regex, try to compile it to ensure it's valid
        if isRegex {
            do {
                _ = try NSRegularExpression(pattern: trimmedPattern, options: [])
                return true
            } catch {
                return false
            }
        }

        return true
    }
}
