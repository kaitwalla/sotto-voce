import UIKit

/// Represents a single key's layout information
struct KeyLayoutInfo {
    let label: String
    let output: String
    let frame: CGRect
    let isModifier: Bool
    let keyType: KeyType

    enum KeyType {
        case character
        case special(SpecialKeyType)
    }

    enum SpecialKeyType {
        case shift
        case delete
        case space
        case returnKey
        case numberToggle
        case globe
        case microphone
    }
}

/// Represents a row of keys
struct KeyRowLayout {
    let keys: [KeyLayoutInfo]
    let frame: CGRect
}

/// Complete keyboard layout
struct KeyboardLayoutInfo {
    let rows: [KeyRowLayout]
    let totalSize: CGSize
}

/// Engine that calculates keyboard layout based on container size and traits
class KeyboardLayoutEngine {

    // MARK: - Constants

    private struct LayoutConstants {
        // Key sizing
        static let minKeyWidth: CGFloat = 30
        static let minKeyHeight: CGFloat = 35
        static let standardKeyHeight: CGFloat = 42
        static let ipadKeyHeight: CGFloat = 55

        // Spacing
        static let keySpacing: CGFloat = 6
        static let rowSpacing: CGFloat = 8
        static let horizontalMargin: CGFloat = 3
        static let verticalMargin: CGFloat = 4

        // Smart keys (no limit needed since row is scrollable)
        static let maxSmartKeysPhone: Int = 100  // Effectively unlimited
        static let maxSmartKeysFloatingSmall: Int = 100
        static let maxSmartKeysFloatingMedium: Int = 100

        // Floating mode detection
        static let floatingWidthThreshold: CGFloat = 400
    }

    // MARK: - Public Methods

    /// Generates hardware keyboard layout (only smart keys with escape and mic first)
    func generateHardwareKeyboardLayout(
        containerSize: CGSize,
        traitCollection: UITraitCollection,
        isFloating: Bool = false,
        dictationEnabled: Bool = false
    ) -> KeyboardLayoutInfo {

        let isIPad = traitCollection.horizontalSizeClass == .regular
        let keyHeight = isIPad ? LayoutConstants.ipadKeyHeight : LayoutConstants.standardKeyHeight

        // Calculate available space
        let availableWidth = containerSize.width - (LayoutConstants.horizontalMargin * 2)

        var rows: [KeyRowLayout] = []
        let currentY = LayoutConstants.verticalMargin

        // Only smart keys row with escape and mic first
        let smartKeysRow = generateHardwareSmartKeysRow(
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight,
            isFloating: isFloating,
            containerWidth: containerSize.width,
            dictationEnabled: dictationEnabled
        )
        rows.append(smartKeysRow)

        return KeyboardLayoutInfo(
            rows: rows,
            totalSize: containerSize
        )
    }

    /// Generates complete keyboard layout for given constraints
    func generateLayout(
        containerSize: CGSize,
        traitCollection: UITraitCollection,
        isFloating: Bool = false,
        dictationEnabled: Bool = false
    ) -> KeyboardLayoutInfo {

        let isIPad = traitCollection.horizontalSizeClass == .regular
        let keyHeight = isIPad ? LayoutConstants.ipadKeyHeight : LayoutConstants.standardKeyHeight

        // Calculate available space
        let availableWidth = containerSize.width - (LayoutConstants.horizontalMargin * 2)

        var rows: [KeyRowLayout] = []
        var currentY = LayoutConstants.verticalMargin

        // 1. Smart Keys Row
        let smartKeysRow = generateSmartKeysRow(
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight,
            isFloating: isFloating,
            containerWidth: containerSize.width
        )
        rows.append(smartKeysRow)
        currentY += smartKeysRow.frame.height + LayoutConstants.rowSpacing

        // 2. QWERTY Top Row (Q-P)
        let topRow = generateQWERTYTopRow(
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight
        )
        rows.append(topRow)
        currentY += keyHeight + LayoutConstants.rowSpacing

        // 3. QWERTY Middle Row (A-L)
        let middleRow = generateQWERTYMiddleRow(
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight
        )
        rows.append(middleRow)
        currentY += keyHeight + LayoutConstants.rowSpacing

        // 4. Bottom Row (shift, Z-M, delete)
        let bottomRow = generateQWERTYBottomRow(
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight
        )
        rows.append(bottomRow)
        currentY += keyHeight + LayoutConstants.rowSpacing

        // 5. Toolbar Row (123, globe, space, mic, return)
        let toolbarRow = generateToolbarRow(
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight,
            dictationEnabled: dictationEnabled
        )
        rows.append(toolbarRow)

        return KeyboardLayoutInfo(
            rows: rows,
            totalSize: containerSize
        )
    }

    // MARK: - Row Generation

    private func generateHardwareSmartKeysRow(
        availableWidth: CGFloat,
        yPosition: CGFloat,
        keyHeight: CGFloat,
        isFloating: Bool,
        containerWidth: CGFloat,
        dictationEnabled: Bool
    ) -> KeyRowLayout {

        // Get default smart keys
        let allSmartKeys = KeyboardLayout.default.smartKeys

        // Use fixed width for each key since row is scrollable
        let keyWidth: CGFloat = 37  // Compact width for smart keys
        let smartKeyHeight = keyHeight * 0.85  // Slightly shorter than standard keys

        var keys: [KeyLayoutInfo] = []
        var currentX = LayoutConstants.horizontalMargin

        // First, add escape key if not already in smart keys
        let hasEscape = allSmartKeys.contains { $0.label == "⎋" }
        if !hasEscape {
            let frame = CGRect(
                x: currentX,
                y: yPosition,
                width: keyWidth,
                height: smartKeyHeight
            )
            keys.append(KeyLayoutInfo(
                label: "⎋",
                output: "\u{001B}",
                frame: frame,
                isModifier: false,
                keyType: .character
            ))
            currentX += keyWidth + LayoutConstants.keySpacing
        }

        // Add microphone key if dictation is enabled
        if dictationEnabled {
            let micWidth: CGFloat = 40
            let frame = CGRect(
                x: currentX,
                y: yPosition,
                width: micWidth,
                height: smartKeyHeight
            )
            keys.append(KeyLayoutInfo(
                label: "⦿",
                output: "",
                frame: frame,
                isModifier: false,
                keyType: .special(.microphone)
            ))
            currentX += micWidth + LayoutConstants.keySpacing
        }

        // Add all smart keys
        for smartKey in allSmartKeys {
            let frame = CGRect(
                x: currentX,
                y: yPosition,
                width: keyWidth,
                height: smartKeyHeight
            )

            keys.append(KeyLayoutInfo(
                label: smartKey.label,
                output: smartKey.output,
                frame: frame,
                isModifier: smartKey.isModifier,
                keyType: .character
            ))

            currentX += keyWidth + LayoutConstants.keySpacing
        }

        let rowFrame = CGRect(
            x: LayoutConstants.horizontalMargin,
            y: yPosition,
            width: availableWidth,
            height: smartKeyHeight
        )

        return KeyRowLayout(keys: keys, frame: rowFrame)
    }

    private func generateSmartKeysRow(
        availableWidth: CGFloat,
        yPosition: CGFloat,
        keyHeight: CGFloat,
        isFloating: Bool,
        containerWidth: CGFloat
    ) -> KeyRowLayout {

        // Get default smart keys
        let allSmartKeys = KeyboardLayout.default.smartKeys

        // Determine how many keys to show based on mode
        let maxKeys: Int
        if isFloating {
            if containerWidth < 300 {
                maxKeys = LayoutConstants.maxSmartKeysFloatingSmall
            } else {
                maxKeys = LayoutConstants.maxSmartKeysFloatingMedium
            }
        } else {
            maxKeys = LayoutConstants.maxSmartKeysPhone
        }

        let visibleKeys = Array(allSmartKeys.prefix(maxKeys))

        // Use fixed width for each key since row is scrollable
        let keyWidth: CGFloat = 37  // Compact width for smart keys (2/3 of standard)
        let smartKeyHeight = keyHeight * 0.85  // Slightly shorter than standard keys

        var keys: [KeyLayoutInfo] = []
        var currentX = LayoutConstants.horizontalMargin

        for smartKey in visibleKeys {
            let frame = CGRect(
                x: currentX,
                y: yPosition,
                width: keyWidth,
                height: smartKeyHeight
            )

            keys.append(KeyLayoutInfo(
                label: smartKey.label,
                output: smartKey.output,
                frame: frame,
                isModifier: smartKey.isModifier,
                keyType: .character
            ))

            currentX += keyWidth + LayoutConstants.keySpacing
        }

        let rowFrame = CGRect(
            x: LayoutConstants.horizontalMargin,
            y: yPosition,
            width: availableWidth,
            height: smartKeyHeight
        )

        return KeyRowLayout(keys: keys, frame: rowFrame)
    }

    private func generateQWERTYTopRow(
        availableWidth: CGFloat,
        yPosition: CGFloat,
        keyHeight: CGFloat
    ) -> KeyRowLayout {

        let characters = ["Q", "W", "E", "R", "T", "Y", "U", "I", "O", "P"]
        return generateCharacterRow(
            characters: characters,
            availableWidth: availableWidth,
            yPosition: yPosition,
            keyHeight: keyHeight
        )
    }

    private func generateQWERTYMiddleRow(
        availableWidth: CGFloat,
        yPosition: CGFloat,
        keyHeight: CGFloat
    ) -> KeyRowLayout {

        let escWidth: CGFloat = 40
        let totalSpacing = LayoutConstants.keySpacing * 9 // 9 spaces (esc + 9 letters - 1)
        let availableForChars = availableWidth - escWidth - totalSpacing
        let charWidth = availableForChars / 9

        var keys: [KeyLayoutInfo] = []
        var currentX = LayoutConstants.horizontalMargin

        // Esc key
        keys.append(KeyLayoutInfo(
            label: "⎋",
            output: "\u{001B}",
            frame: CGRect(x: currentX, y: yPosition, width: escWidth, height: keyHeight),
            isModifier: false,
            keyType: .character
        ))
        currentX += escWidth + LayoutConstants.keySpacing

        // ASDFGHJKL keys
        for char in ["A", "S", "D", "F", "G", "H", "J", "K", "L"] {
            keys.append(KeyLayoutInfo(
                label: char,
                output: char.lowercased(),
                frame: CGRect(x: currentX, y: yPosition, width: charWidth, height: keyHeight),
                isModifier: false,
                keyType: .character
            ))
            currentX += charWidth + LayoutConstants.keySpacing
        }

        let rowFrame = CGRect(
            x: LayoutConstants.horizontalMargin,
            y: yPosition,
            width: availableWidth,
            height: keyHeight
        )

        return KeyRowLayout(keys: keys, frame: rowFrame)
    }

    private func generateQWERTYBottomRow(
        availableWidth: CGFloat,
        yPosition: CGFloat,
        keyHeight: CGFloat
    ) -> KeyRowLayout {

        let characters = ["Z", "X", "C", "V", "B", "N", "M"]
        let shiftWidth: CGFloat = 45
        let deleteWidth: CGFloat = 45

        let totalSpacing = CGFloat(characters.count + 1) * LayoutConstants.keySpacing
        let availableForCharacters = availableWidth - shiftWidth - deleteWidth - totalSpacing
        let charKeyWidth = availableForCharacters / CGFloat(characters.count)

        var keys: [KeyLayoutInfo] = []
        var currentX = LayoutConstants.horizontalMargin

        // Shift key
        keys.append(KeyLayoutInfo(
            label: "⇧",
            output: "",
            frame: CGRect(x: currentX, y: yPosition, width: shiftWidth, height: keyHeight),
            isModifier: true,
            keyType: .special(.shift)
        ))
        currentX += shiftWidth + LayoutConstants.keySpacing

        // Character keys
        for char in characters {
            let frame = CGRect(x: currentX, y: yPosition, width: charKeyWidth, height: keyHeight)
            keys.append(KeyLayoutInfo(
                label: char,
                output: char.lowercased(),
                frame: frame,
                isModifier: false,
                keyType: .character
            ))
            currentX += charKeyWidth + LayoutConstants.keySpacing
        }

        // Delete key
        keys.append(KeyLayoutInfo(
            label: "⌫",
            output: "",
            frame: CGRect(x: currentX, y: yPosition, width: deleteWidth, height: keyHeight),
            isModifier: false,
            keyType: .special(.delete)
        ))

        let rowFrame = CGRect(
            x: LayoutConstants.horizontalMargin,
            y: yPosition,
            width: availableWidth,
            height: keyHeight
        )

        return KeyRowLayout(keys: keys, frame: rowFrame)
    }

    private func generateCharacterRow(
        characters: [String],
        availableWidth: CGFloat,
        yPosition: CGFloat,
        keyHeight: CGFloat,
        horizontalInset: CGFloat = 0
    ) -> KeyRowLayout {

        let adjustedWidth = availableWidth - (horizontalInset * 2)
        let totalSpacing = CGFloat(characters.count - 1) * LayoutConstants.keySpacing
        let keyWidth = (adjustedWidth - totalSpacing) / CGFloat(characters.count)

        var keys: [KeyLayoutInfo] = []
        var currentX = LayoutConstants.horizontalMargin + horizontalInset

        for char in characters {
            let frame = CGRect(
                x: currentX,
                y: yPosition,
                width: keyWidth,
                height: keyHeight
            )

            keys.append(KeyLayoutInfo(
                label: char,
                output: char.lowercased(),
                frame: frame,
                isModifier: false,
                keyType: .character
            ))

            currentX += keyWidth + LayoutConstants.keySpacing
        }

        let rowFrame = CGRect(
            x: LayoutConstants.horizontalMargin,
            y: yPosition,
            width: availableWidth,
            height: keyHeight
        )

        return KeyRowLayout(keys: keys, frame: rowFrame)
    }

    private func generateToolbarRow(
        availableWidth: CGFloat,
        yPosition: CGFloat,
        keyHeight: CGFloat,
        dictationEnabled: Bool = false
    ) -> KeyRowLayout {
        return makeToolbarRow(
            toggleLabel: "123",
            availableWidth: availableWidth,
            yPosition: yPosition,
            keyHeight: keyHeight,
            dictationEnabled: dictationEnabled
        )
    }

    private func makeToolbarRow(
        toggleLabel: String,
        availableWidth: CGFloat,
        yPosition: CGFloat,
        keyHeight: CGFloat,
        dictationEnabled: Bool = false
    ) -> KeyRowLayout {

        let smallKeyWidth: CGFloat = 45
        let micKeyWidth: CGFloat = 40

        // Calculate spacebar width (takes remaining space)
        // If dictation is disabled, spacebar gets the mic key's space
        let micSpaceUsed = dictationEnabled ? micKeyWidth + LayoutConstants.keySpacing : 0
        let totalFixedWidth = (smallKeyWidth * 2) + micSpaceUsed + (LayoutConstants.keySpacing * 2)
        let spacebarWidth = availableWidth - totalFixedWidth

        var keys: [KeyLayoutInfo] = []
        var currentX = LayoutConstants.horizontalMargin

        // Toggle key (123 or ABC)
        keys.append(KeyLayoutInfo(
            label: toggleLabel,
            output: "",
            frame: CGRect(x: currentX, y: yPosition, width: smallKeyWidth, height: keyHeight),
            isModifier: false,
            keyType: .special(.numberToggle)
        ))
        currentX += smallKeyWidth + LayoutConstants.keySpacing

        // Spacebar (expands to fill available space)
        keys.append(KeyLayoutInfo(
            label: "space",
            output: " ",
            frame: CGRect(x: currentX, y: yPosition, width: spacebarWidth, height: keyHeight),
            isModifier: false,
            keyType: .special(.space)
        ))
        currentX += spacebarWidth + LayoutConstants.keySpacing

        // Mic key (only if dictation is enabled)
        if dictationEnabled {
            keys.append(KeyLayoutInfo(
                label: "⦿",
                output: "",
                frame: CGRect(x: currentX, y: yPosition, width: micKeyWidth, height: keyHeight),
                isModifier: false,
                keyType: .special(.microphone)
            ))
            currentX += micKeyWidth + LayoutConstants.keySpacing
        }

        // Return key
        keys.append(KeyLayoutInfo(
            label: "↵",
            output: "",
            frame: CGRect(x: currentX, y: yPosition, width: smallKeyWidth, height: keyHeight),
            isModifier: false,
            keyType: .special(.returnKey)
        ))

        let rowFrame = CGRect(
            x: LayoutConstants.horizontalMargin,
            y: yPosition,
            width: availableWidth,
            height: keyHeight
        )

        return KeyRowLayout(keys: keys, frame: rowFrame)
    }

    // MARK: - Numbers Layout

    func generateNumbersLayout(
        containerSize: CGSize,
        traitCollection: UITraitCollection,
        isFloating: Bool = false,
        dictationEnabled: Bool = false
    ) -> KeyboardLayoutInfo {

        let isIPad = traitCollection.horizontalSizeClass == .regular
        let keyHeight = isIPad ? LayoutConstants.ipadKeyHeight : LayoutConstants.standardKeyHeight
        let availableWidth = containerSize.width - (LayoutConstants.horizontalMargin * 2)

        var rows: [KeyRowLayout] = []
        var currentY = LayoutConstants.verticalMargin

        // Row 0: Smart Keys (same as letters)
        let smartKeysRow = generateSmartKeysRow(
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight,
            isFloating: isFloating,
            containerWidth: containerSize.width
        )
        rows.append(smartKeysRow)
        currentY += keyHeight + LayoutConstants.rowSpacing

        // Row 1: 1 2 3 4 5 6 7 8 9 0
        let numbersRow1 = generateCharacterRow(
            characters: ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"],
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight
        )
        rows.append(numbersRow1)
        currentY += keyHeight + LayoutConstants.rowSpacing

        // Row 2: - / : ; ( ) $ & @ "
        let numbersRow2 = generateCharacterRow(
            characters: ["-", "/", ":", ";", "(", ")", "$", "&", "@", "\""],
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight
        )
        rows.append(numbersRow2)
        currentY += keyHeight + LayoutConstants.rowSpacing

        // Row 3: #+=  . , ? ! ' delete
        let symbolsWidth: CGFloat = 45
        let deleteWidth: CGFloat = 45
        let totalSpacing = LayoutConstants.keySpacing * 6  // 6 spaces between 7 items (#+= + 5 chars + delete)
        let availableForChars = availableWidth - symbolsWidth - deleteWidth - totalSpacing
        let charWidth = availableForChars / 5  // 5 character keys

        var row3Keys: [KeyLayoutInfo] = []
        var currentX = LayoutConstants.horizontalMargin

        // #+= button (switches to symbols)
        row3Keys.append(KeyLayoutInfo(
            label: "#+=",
            output: "",
            frame: CGRect(x: currentX, y: currentY, width: symbolsWidth, height: keyHeight),
            isModifier: false,
            keyType: .special(.numberToggle)
        ))
        currentX += symbolsWidth + LayoutConstants.keySpacing

        // Character keys
        for char in [".", ",", "?", "!", "'"] {
            row3Keys.append(KeyLayoutInfo(
                label: char,
                output: char,
                frame: CGRect(x: currentX, y: currentY, width: charWidth, height: keyHeight),
                isModifier: false,
                keyType: .character
            ))
            currentX += charWidth + LayoutConstants.keySpacing
        }

        // Delete key
        row3Keys.append(KeyLayoutInfo(
            label: "⌫",
            output: "",
            frame: CGRect(x: currentX, y: currentY, width: deleteWidth, height: keyHeight),
            isModifier: false,
            keyType: .special(.delete)
        ))

        rows.append(KeyRowLayout(keys: row3Keys, frame: CGRect(x: LayoutConstants.horizontalMargin, y: currentY, width: availableWidth, height: keyHeight)))
        currentY += keyHeight + LayoutConstants.rowSpacing

        // Row 4: Toolbar (ABC, globe, space, return)
        let toolbarRow = generateNumbersToolbarRow(
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight,
            dictationEnabled: dictationEnabled
        )
        rows.append(toolbarRow)

        return KeyboardLayoutInfo(rows: rows, totalSize: containerSize)
    }

    // MARK: - Symbols Layout

    func generateSymbolsLayout(
        containerSize: CGSize,
        traitCollection: UITraitCollection,
        isFloating: Bool = false,
        dictationEnabled: Bool = false
    ) -> KeyboardLayoutInfo {

        let isIPad = traitCollection.horizontalSizeClass == .regular
        let keyHeight = isIPad ? LayoutConstants.ipadKeyHeight : LayoutConstants.standardKeyHeight
        let availableWidth = containerSize.width - (LayoutConstants.horizontalMargin * 2)

        var rows: [KeyRowLayout] = []
        var currentY = LayoutConstants.verticalMargin

        // Row 0: Smart Keys (same as letters)
        let smartKeysRow = generateSmartKeysRow(
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight,
            isFloating: isFloating,
            containerWidth: containerSize.width
        )
        rows.append(smartKeysRow)
        currentY += keyHeight + LayoutConstants.rowSpacing

        // Row 1: [ ] { } # % ^ * + =
        let symbolsRow1 = generateCharacterRow(
            characters: ["[", "]", "{", "}", "#", "%", "^", "*", "+", "="],
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight
        )
        rows.append(symbolsRow1)
        currentY += keyHeight + LayoutConstants.rowSpacing

        // Row 2: _ \ | ~ < > € £ ¥ •
        let symbolsRow2 = generateCharacterRow(
            characters: ["_", "\\", "|", "~", "<", ">", "€", "£", "¥", "•"],
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight
        )
        rows.append(symbolsRow2)
        currentY += keyHeight + LayoutConstants.rowSpacing

        // Row 3: 123  . , ? ! ' delete
        let numbersButtonWidth: CGFloat = 45
        let deleteWidth: CGFloat = 45
        let totalSpacing = LayoutConstants.keySpacing * 6  // 7 items = 6 gaps
        let availableForChars = availableWidth - numbersButtonWidth - deleteWidth - totalSpacing
        let charWidth = availableForChars / 5

        var row3Keys: [KeyLayoutInfo] = []
        var currentX = LayoutConstants.horizontalMargin

        // 123 button (switches back to numbers)
        row3Keys.append(KeyLayoutInfo(
            label: "123",
            output: "",
            frame: CGRect(x: currentX, y: currentY, width: numbersButtonWidth, height: keyHeight),
            isModifier: false,
            keyType: .special(.numberToggle)
        ))
        currentX += numbersButtonWidth + LayoutConstants.keySpacing

        // Character keys
        for char in [".", ",", "?", "!", "'"] {
            row3Keys.append(KeyLayoutInfo(
                label: char,
                output: char,
                frame: CGRect(x: currentX, y: currentY, width: charWidth, height: keyHeight),
                isModifier: false,
                keyType: .character
            ))
            currentX += charWidth + LayoutConstants.keySpacing
        }

        // Delete key
        row3Keys.append(KeyLayoutInfo(
            label: "⌫",
            output: "",
            frame: CGRect(x: currentX, y: currentY, width: deleteWidth, height: keyHeight),
            isModifier: false,
            keyType: .special(.delete)
        ))

        rows.append(KeyRowLayout(keys: row3Keys, frame: CGRect(x: LayoutConstants.horizontalMargin, y: currentY, width: availableWidth, height: keyHeight)))
        currentY += keyHeight + LayoutConstants.rowSpacing

        // Row 4: Toolbar (ABC, globe, space, return)
        let toolbarRow = generateNumbersToolbarRow(
            availableWidth: availableWidth,
            yPosition: currentY,
            keyHeight: keyHeight,
            dictationEnabled: dictationEnabled
        )
        rows.append(toolbarRow)

        return KeyboardLayoutInfo(rows: rows, totalSize: containerSize)
    }

    private func generateNumbersToolbarRow(
        availableWidth: CGFloat,
        yPosition: CGFloat,
        keyHeight: CGFloat,
        dictationEnabled: Bool = false
    ) -> KeyRowLayout {
        return makeToolbarRow(
            toggleLabel: "ABC",
            availableWidth: availableWidth,
            yPosition: yPosition,
            keyHeight: keyHeight,
            dictationEnabled: dictationEnabled
        )
    }
}
