import Foundation

/// Represents different keyboard layout types
/// TODO: Wire this into KeyboardLayout model when implementing Phase 2 layout switching
enum KeyboardLayoutType: String, Codable, CaseIterable {
    case qwerty
    case symbols
    case numbers
}

/// Represents a custom key definition
struct CustomKey: Codable, Identifiable, Equatable {
    var id: UUID
    var label: String
    var output: String
    var alternates: [String]  // Long-press alternatives

    init(
        id: UUID = UUID(),
        label: String,
        output: String,
        alternates: [String] = []
    ) {
        self.id = id
        self.label = label
        self.output = output
        self.alternates = alternates
    }
}

/// Represents a keyboard layout configuration
struct KeyboardLayout: Codable, Identifiable, Equatable {
    var id: UUID
    var name: String
    var smartKeys: [CustomKey]  // Developer-focused keys in top row
    var hapticFeedbackEnabled: Bool
    var keySoundEnabled: Bool
    var longPressDuration: TimeInterval  // In seconds

    init(
        id: UUID = UUID(),
        name: String,
        smartKeys: [CustomKey] = [],
        hapticFeedbackEnabled: Bool = true,
        keySoundEnabled: Bool = false,
        longPressDuration: TimeInterval = 0.5
    ) {
        self.id = id
        self.name = name
        self.smartKeys = smartKeys
        self.hapticFeedbackEnabled = hapticFeedbackEnabled
        self.keySoundEnabled = keySoundEnabled
        self.longPressDuration = longPressDuration
    }

    /// Returns the default keyboard layout with developer keys
    static var `default`: KeyboardLayout {
        KeyboardLayout(
            name: "Default",
            smartKeys: [
                CustomKey(label: "Esc", output: "\u{001B}", alternates: []),
                CustomKey(label: "Tab", output: "\t", alternates: []),
                CustomKey(label: "{", output: "{", alternates: ["}", "[", "]"]),
                CustomKey(label: "}", output: "}", alternates: ["{", "[", "]"]),
                CustomKey(label: "(", output: "(", alternates: [")", "[", "]"]),
                CustomKey(label: ")", output: ")", alternates: ["(", "[", "]"]),
                CustomKey(label: ";", output: ";", alternates: [":"]),
                CustomKey(label: "=", output: "=", alternates: ["==", "==="]),
                CustomKey(label: "|", output: "|", alternates: ["||", "&", "&&"]),
                CustomKey(label: "`", output: "`", alternates: ["```"]),
            ],
            hapticFeedbackEnabled: true,
            keySoundEnabled: false,
            longPressDuration: 0.5
        )
    }

    /// Validates that the layout configuration is valid
    var isValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty &&
        longPressDuration >= 0.1 && longPressDuration <= 2.0
    }
}
