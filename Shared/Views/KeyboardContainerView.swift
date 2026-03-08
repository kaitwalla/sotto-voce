import UIKit

/// Container view that renders the full keyboard layout
class KeyboardContainerView: UIView {

    // MARK: - Properties

    private let layoutEngine: KeyboardLayoutEngine
    private var keyButtons: [KeyButton] = []
    private var modifierKeys: [String: KeyButton] = [:] // Track modifier keys (Ctrl, Shift)
    private var smartKeysScrollView: UIScrollView?

    // Text input proxy and controller reference
    weak var textDocumentProxy: UITextDocumentProxy?
    weak var keyboardViewController: UIInputViewController?

    // Configuration
    var keyboardLayout: KeyboardLayout
    var isFloating: Bool = false {
        didSet {
            if isFloating != oldValue {
                setNeedsLayout()
            }
        }
    }

    // Cached dictation setting (read from shared UserDefaults)
    private var dictationEnabled: Bool = false

    // Layout mode tracking
    private var currentLayoutMode: LayoutMode = .letters
    private var hasInitializedLayout = false
    private var needsLayoutRegeneration = false

    private enum LayoutMode {
        case letters
        case numbers
        case symbols
    }

    // MARK: - Initialization

    init(layout: KeyboardLayout = .default) {
        self.layoutEngine = KeyboardLayoutEngine()
        self.keyboardLayout = layout
        super.init(frame: .zero)

        // Set background to clear so blur effect shows through
        backgroundColor = .clear

        // Enable user interaction for the container
        isUserInteractionEnabled = true

        // Load dictation setting
        refreshDictationSetting()

        // Register for trait changes (iOS 17+)
        registerForTraitChanges([UITraitHorizontalSizeClass.self]) { (self: Self, previousTraitCollection: UITraitCollection) in
            self.needsLayoutRegeneration = true
            self.setNeedsLayout()
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Settings

    private func refreshDictationSetting() {
        let defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
        dictationEnabled = defaults?.bool(forKey: "dictationEnabled") ?? false
    }

    // MARK: - Layout

    override func layoutSubviews() {
        super.layoutSubviews()

        // Only regenerate layout if we have valid bounds and haven't initialized yet
        guard bounds.size.width > 0 && bounds.size.height > 0 else { return }

        if !hasInitializedLayout || needsLayoutRegeneration {
            regenerateLayout()
            hasInitializedLayout = true
            needsLayoutRegeneration = false
        }
    }

    private func regenerateLayout() {
        // Clear existing buttons and scroll view
        keyButtons.forEach { $0.removeFromSuperview() }
        keyButtons.removeAll()
        modifierKeys.removeAll()
        smartKeysScrollView?.removeFromSuperview()
        smartKeysScrollView = nil

        // Account for safe area insets - add top padding to avoid system chrome
        // Only add padding if no safe area (e.g., no notch/island)
        let topInset: CGFloat = safeAreaInsets.top > 0 ? 0 : 10

        // Adjust bounds to account for top inset
        var adjustedBounds = bounds
        adjustedBounds.origin.y += topInset
        adjustedBounds.size.height -= topInset

        // Generate layout based on current mode
        let traitCollection = self.traitCollection
        let layout: KeyboardLayoutInfo

        switch currentLayoutMode {
        case .letters:
            layout = layoutEngine.generateLayout(
                containerSize: adjustedBounds.size,
                traitCollection: traitCollection,
                isFloating: isFloating,
                dictationEnabled: dictationEnabled
            )
        case .numbers:
            layout = layoutEngine.generateNumbersLayout(
                containerSize: adjustedBounds.size,
                traitCollection: traitCollection,
                isFloating: isFloating,
                dictationEnabled: dictationEnabled
            )
        case .symbols:
            layout = layoutEngine.generateSymbolsLayout(
                containerSize: adjustedBounds.size,
                traitCollection: traitCollection,
                isFloating: isFloating,
                dictationEnabled: dictationEnabled
            )
        }

        // Create key buttons from layout
        // First row is smart keys - make it scrollable
        for (index, row) in layout.rows.enumerated() {
            if index == 0 {
                // Smart keys row - create scrollable
                createScrollableSmartKeysRow(from: row, topInset: topInset)
            } else {
                // Regular rows
                for keyInfo in row.keys {
                    createKeyButton(from: keyInfo, topInset: topInset)
                }
            }
        }
    }

    private func createScrollableSmartKeysRow(from row: KeyRowLayout, topInset: CGFloat) {
        // Create scroll view for smart keys - offset by top inset
        var frame = row.frame
        frame.origin.y += topInset
        let scrollView = UIScrollView(frame: frame)
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.bounces = true
        scrollView.backgroundColor = .clear

        // Calculate total content width
        var contentWidth: CGFloat = 0
        var smartKeyButtons: [KeyButton] = []

        for keyInfo in row.keys {
            let button = KeyButton(
                label: keyInfo.label,
                output: keyInfo.output,
                frame: CGRect(x: contentWidth, y: 0, width: keyInfo.frame.width, height: keyInfo.frame.height),
                alternates: [],
                isModifier: keyInfo.isModifier
            )

            button.hapticEnabled = keyboardLayout.hapticFeedbackEnabled

            // Set up tap handler
            button.onTap = { [weak self] output in
                self?.handleKeyTap(output: output, keyType: keyInfo.keyType, label: keyInfo.label)
            }

            // Set up double-tap handler for Escape key
            if keyInfo.label == "⎋" {
                button.onDoubleTap = { [weak self] _ in
                    self?.dismissKeyboard()
                }
            }

            // Track modifier keys
            if keyInfo.isModifier {
                modifierKeys[keyInfo.label] = button
            }

            scrollView.addSubview(button)
            smartKeyButtons.append(button)
            keyButtons.append(button)

            contentWidth += keyInfo.frame.width + 8 // Add spacing
        }

        // Set content size
        scrollView.contentSize = CGSize(width: contentWidth, height: row.frame.height)

        addSubview(scrollView)
        smartKeysScrollView = scrollView
    }

    // MARK: - Key Button Creation

    private func createKeyButton(from keyInfo: KeyLayoutInfo, topInset: CGFloat) {
        // Offset frame by top inset
        var frame = keyInfo.frame
        frame.origin.y += topInset

        let button = KeyButton(
            label: keyInfo.label,
            output: keyInfo.output,
            frame: frame,
            alternates: [],
            isModifier: keyInfo.isModifier
        )

        button.hapticEnabled = keyboardLayout.hapticFeedbackEnabled

        // Set up tap handler
        button.onTap = { [weak self] output in
            self?.handleKeyTap(output: output, keyType: keyInfo.keyType, label: keyInfo.label)
        }

        // Set up double-tap handler for Escape key
        if keyInfo.label == "⎋" {
            button.onDoubleTap = { [weak self] _ in
                self?.dismissKeyboard()
            }
        }

        // Track modifier keys
        if keyInfo.isModifier {
            modifierKeys[keyInfo.label] = button
        }

        addSubview(button)
        keyButtons.append(button)
    }

    // MARK: - Key Handling

    private func handleKeyTap(output: String, keyType: KeyLayoutInfo.KeyType, label: String) {
        guard let proxy = textDocumentProxy else { return }

        // Handle arrow keys
        if label == "←" {
            proxy.adjustTextPosition(byCharacterOffset: -1)
            return
        } else if label == "→" {
            proxy.adjustTextPosition(byCharacterOffset: 1)
            return
        } else if label == "↑" {
            // Move up one line (approximate - move back by average line length)
            // Note: UITextDocumentProxy doesn't have direct line navigation
            // This is a basic approximation
            if let context = proxy.documentContextBeforeInput, !context.isEmpty {
                // Try to find the previous newline
                if let lastNewline = context.lastIndex(of: "\n") {
                    let distanceToNewline = context.distance(from: lastNewline, to: context.endIndex)
                    proxy.adjustTextPosition(byCharacterOffset: -distanceToNewline - 1)
                } else {
                    // No newline found - move to start of document
                    proxy.adjustTextPosition(byCharacterOffset: -context.count)
                }
            }
            return
        } else if label == "↓" {
            // Move down one line (approximate)
            if let contextAfter = proxy.documentContextAfterInput {
                // Try to find the next newline
                if let nextNewline = contextAfter.firstIndex(of: "\n") {
                    let distanceToNewline = contextAfter.distance(from: contextAfter.startIndex, to: nextNewline)
                    proxy.adjustTextPosition(byCharacterOffset: distanceToNewline + 1)
                } else if !contextAfter.isEmpty {
                    // No newline found - move to end of document
                    proxy.adjustTextPosition(byCharacterOffset: contextAfter.count)
                }
                // If contextAfter is empty, we're already at the end, do nothing
            }
            return
        }

        switch keyType {
        case .character:
            insertCharacter(output, withModifiers: label)

        case .special(let specialType):
            handleSpecialKey(specialType, proxy: proxy)
        }
    }

    private func insertCharacter(_ output: String, withModifiers label: String) {
        guard let proxy = textDocumentProxy else { return }

        // Check for active modifiers
        let ctrlActive = modifierKeys["^"]?.isActive ?? false
        let cmdActive = modifierKeys["⌘"]?.isActive ?? false
        let altActive = modifierKeys["⌥"]?.isActive ?? false

        // Handle Ctrl modifier (sends control characters)
        if ctrlActive {
            if let char = label.uppercased().first,
               let asciiValue = char.asciiValue,
               asciiValue >= 65 && asciiValue <= 90 { // A-Z
                let controlChar = UnicodeScalar(asciiValue - 64) // Ctrl+A = 1, etc.
                proxy.insertText(String(controlChar))
            }
            modifierKeys["^"]?.isActive = false
        }
        // Handle Cmd/Alt modifiers (for reference, iOS keyboards can't send these but we'll show them)
        else if cmdActive || altActive {
            // iOS keyboards can't actually send Cmd/Alt key events
            // But we can insert the character and deactivate the modifier
            proxy.insertText(output)
            modifierKeys["⌘"]?.isActive = false
            modifierKeys["⌥"]?.isActive = false
        }
        else {
            // Normal character insertion
            proxy.insertText(output)
        }
    }

    private func handleSpecialKey(_ type: KeyLayoutInfo.SpecialKeyType, proxy: UITextDocumentProxy) {
        switch type {
        case .delete:
            proxy.deleteBackward()

        case .space:
            proxy.insertText(" ")

        case .returnKey:
            proxy.insertText("\n")

        case .shift:
            // TODO: Implement shift key toggle
            // - Add isShiftActive Bool property to KeyboardContainerView
            // - Toggle isShiftActive when shift key is pressed
            // - Update all character key labels (a->A, etc.) when shift state changes
            // - Call regenerateLayout() or updateKeyLabels() to refresh UI
            // - Consider auto-shift after punctuation (., !, ?)
            break

        case .numberToggle:
            // Cycle through layouts: letters -> numbers -> symbols -> letters
            switch currentLayoutMode {
            case .letters:
                currentLayoutMode = .numbers
            case .numbers:
                currentLayoutMode = .symbols
            case .symbols:
                currentLayoutMode = .letters
            }
            regenerateLayout()

        case .globe:
            // Trigger keyboard switcher
            keyboardViewController?.advanceToNextInputMode()

        case .microphone:
            handleMicrophoneButton()
        }
    }

    // MARK: - Keyboard Dismissal

    private func dismissKeyboard() {
        keyboardViewController?.dismissKeyboard()
    }

    // MARK: - Recording (Phase 4)

    private var recordingView: RecordingView?

    private func handleMicrophoneButton() {
        // Show recording view directly
        showRecordingView()
    }

    private func showRecordingView() {
        // Create recording view if it doesn't exist
        if recordingView == nil {
            let recording = RecordingView(frame: bounds)
            recording.translatesAutoresizingMaskIntoConstraints = false

            // Set up callbacks
            recording.onCancel = { [weak self] in
                self?.hideRecordingView()
            }

            recording.onComplete = { [weak self] transcribedText in
                self?.insertTranscribedText(transcribedText)
                self?.hideRecordingView()
            }

            recordingView = recording
        }

        // Add recording view
        if let recordingView = recordingView {
            addSubview(recordingView)

            NSLayoutConstraint.activate([
                recordingView.leadingAnchor.constraint(equalTo: leadingAnchor),
                recordingView.trailingAnchor.constraint(equalTo: trailingAnchor),
                recordingView.topAnchor.constraint(equalTo: topAnchor),
                recordingView.bottomAnchor.constraint(equalTo: bottomAnchor)
            ])

            // Start recording
            Task {
                do {
                    try await recordingView.startRecording()
                } catch {
                    print("Failed to start recording: \(error)")
                    hideRecordingView()
                }
            }
        }
    }

    private func hideRecordingView() {
        recordingView?.removeFromSuperview()
    }

    private func insertTranscribedText(_ text: String) {
        textDocumentProxy?.insertText(text)
    }

}
