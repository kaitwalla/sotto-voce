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

    // Callback for recording state changes
    var onRecordingStateChanged: ((Bool) -> Void)?

    // Configuration
    var keyboardLayout: KeyboardLayout
    var isFloating: Bool = false {
        didSet {
            if isFloating != oldValue {
                setNeedsLayout()
            }
        }
    }
    var isHardwareKeyboardConnected: Bool = false {
        didSet {
            if isHardwareKeyboardConnected != oldValue {
                needsLayoutRegeneration = true
                setNeedsLayout()
            }
        }
    }

    // Cached dictation setting (read from shared UserDefaults)
    private var dictationEnabled: Bool = false

    // Theme configuration
    private var currentTheme: ColorTheme = .rainbow

    // Layout mode tracking
    private var currentLayoutMode: LayoutMode = .letters
    private var hasInitializedLayout = false
    private var needsLayoutRegeneration = false

    private enum LayoutMode {
        case letters
        case numbers
        case symbols
    }

    // Delete key progressive deletion
    private var deleteTimer: Timer?
    private var deleteStartTime: TimeInterval = 0
    private var deleteCount: Int = 0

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

        // Load theme setting
        if let defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier),
           let themeString = defaults.string(forKey: "colorTheme"),
           let theme = ColorTheme(rawValue: themeString) {
            currentTheme = theme
        }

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

        if isHardwareKeyboardConnected {
            // Hardware keyboard mode: only show smart keys row with escape and mic
            layout = layoutEngine.generateHardwareKeyboardLayout(
                containerSize: adjustedBounds.size,
                traitCollection: traitCollection,
                isFloating: isFloating,
                dictationEnabled: dictationEnabled
            )
        } else {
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
            // Determine if this is a microphone button and apply theme color/gradient to icon
            var iconColor: UIColor? = nil
            var iconGradientColors: [UIColor]? = nil

            if case .special(.microphone) = keyInfo.keyType {
                if currentTheme.recordButtonUsesGradient {
                    iconGradientColors = currentTheme.recordButtonIconGradientColors
                } else {
                    iconColor = currentTheme.recordButtonIconColor
                }
            }

            let button = KeyButton(
                label: keyInfo.label,
                output: keyInfo.output,
                frame: CGRect(x: contentWidth, y: 0, width: keyInfo.frame.width, height: keyInfo.frame.height),
                alternates: [],
                isModifier: keyInfo.isModifier,
                customIconColor: iconColor,
                iconGradientColors: iconGradientColors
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

        // Determine if this is a microphone button and apply theme color/gradient to icon
        var iconColor: UIColor? = nil
        var iconGradientColors: [UIColor]? = nil

        if case .special(.microphone) = keyInfo.keyType {
            if currentTheme.recordButtonUsesGradient {
                iconGradientColors = currentTheme.recordButtonIconGradientColors
            } else {
                iconColor = currentTheme.recordButtonIconColor
            }
        }

        let button = KeyButton(
            label: keyInfo.label,
            output: keyInfo.output,
            frame: frame,
            alternates: [],
            isModifier: keyInfo.isModifier,
            customIconColor: iconColor,
            iconGradientColors: iconGradientColors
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

        // Special handling for delete key - add progressive deletion on hold
        if case .special(.delete) = keyInfo.keyType {
            // Override touch handling for delete key
            let longPressGesture = UILongPressGestureRecognizer(target: self, action: #selector(handleDeleteLongPress(_:)))
            longPressGesture.minimumPressDuration = 0.3
            button.addGestureRecognizer(longPressGesture)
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

    // MARK: - Progressive Delete

    @objc private func handleDeleteLongPress(_ gesture: UILongPressGestureRecognizer) {
        guard textDocumentProxy != nil else { return }

        switch gesture.state {
        case .began:
            // Start progressive deletion
            deleteStartTime = Date().timeIntervalSince1970
            deleteCount = 0
            startDeleteTimer()

        case .ended, .cancelled:
            // Stop deletion
            stopDeleteTimer()

        default:
            break
        }
    }

    private func startDeleteTimer() {
        // Stop any existing timer
        stopDeleteTimer()

        // Create repeating timer for progressive deletion
        deleteTimer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            self?.performProgressiveDeletion()
        }
    }

    private func stopDeleteTimer() {
        deleteTimer?.invalidate()
        deleteTimer = nil
    }

    private func performProgressiveDeletion() {
        guard let proxy = textDocumentProxy else { return }

        let elapsed = Date().timeIntervalSince1970 - deleteStartTime
        deleteCount += 1

        // Phase 1: Character deletion (0-1 second)
        if elapsed < 1.0 {
            // Delete one character, fast repeat
            proxy.deleteBackward()
        }
        // Phase 2: Word deletion (1-2 seconds)
        else if elapsed < 2.0 {
            // Delete word every 2-3 iterations (~0.2-0.3 seconds)
            if deleteCount % 2 == 0 {
                deleteWord(proxy: proxy)
            }
        }
        // Phase 3: Multiple word deletion (2+ seconds)
        else {
            // Delete multiple words every iteration
            deleteWord(proxy: proxy)
            deleteWord(proxy: proxy)
        }
    }

    private func deleteWord(proxy: UITextDocumentProxy) {
        // Get text before cursor
        guard let beforeText = proxy.documentContextBeforeInput else {
            proxy.deleteBackward()
            return
        }

        // Find the last word boundary (space, punctuation, etc.)
        var deleteCount = 0
        var foundNonWhitespace = false

        for char in beforeText.reversed() {
            if char.isWhitespace || char.isPunctuation {
                if foundNonWhitespace {
                    // Found the start of the word
                    break
                }
                // Skip leading whitespace
                deleteCount += 1
            } else {
                foundNonWhitespace = true
                deleteCount += 1
            }
        }

        // Delete the characters
        for _ in 0..<max(1, deleteCount) {
            proxy.deleteBackward()
        }
    }

    // MARK: - Keyboard Dismissal

    private func dismissKeyboard() {
        keyboardViewController?.dismissKeyboard()
    }

    // MARK: - Recording (Phase 4)

    private var recordingView: RecordingView?
    private var errorOverlay: UIView?

    private func handleMicrophoneButton() {
        // Show recording view directly
        showRecordingView()
    }

    private func showRecordingView() {
        // Notify that recording is starting (expand keyboard if hardware keyboard is active)
        onRecordingStateChanged?(true)

        // Hide keyboard keys when NOT using hardware keyboard
        if !isHardwareKeyboardConnected {
            // Hide all key buttons to prevent them from showing through
            keyButtons.forEach { $0.isHidden = true }
        }

        // Hide smart keys when hardware keyboard is connected
        if isHardwareKeyboardConnected {
            smartKeysScrollView?.isHidden = true
        }

        // Create recording view if it doesn't exist
        if recordingView == nil {
            let recording = RecordingView(frame: bounds)
            recording.translatesAutoresizingMaskIntoConstraints = false

            // Apply current theme
            recording.setTheme(currentTheme)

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

                    // Hide recording view first
                    await MainActor.run {
                        hideRecordingView()

                        // Show error overlay after a brief delay
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                            self.showRecordingError(error)
                        }
                    }
                }
            }
        }
    }

    private func hideRecordingView() {
        recordingView?.removeFromSuperview()

        // Show keyboard keys again when NOT using hardware keyboard
        if !isHardwareKeyboardConnected {
            // Show all key buttons again
            keyButtons.forEach { $0.isHidden = false }
        }

        // Show smart keys again when hardware keyboard is connected
        if isHardwareKeyboardConnected {
            smartKeysScrollView?.isHidden = false
        }

        // Notify that recording has stopped (collapse keyboard if hardware keyboard is active)
        onRecordingStateChanged?(false)
    }

    private func insertTranscribedText(_ text: String) {
        textDocumentProxy?.insertText(text)
    }

    // MARK: - Error Handling

    private func showRecordingError(_ error: Error) {

        // Remove any existing error overlay
        errorOverlay?.removeFromSuperview()

        // Create error overlay with blur
        let overlay = UIView(frame: bounds)
        let blurEffect = UIBlurEffect(style: .systemChromeMaterial)
        let blurView = UIVisualEffectView(effect: blurEffect)
        blurView.frame = overlay.bounds
        blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        overlay.addSubview(blurView)


        // Error container with subtle styling
        let container = UIView()
        container.backgroundColor = UIColor.secondarySystemBackground
        container.layer.cornerRadius = 16
        container.layer.shadowColor = UIColor.black.cgColor
        container.layer.shadowOpacity = 0.15
        container.layer.shadowRadius = 20
        container.layer.shadowOffset = CGSize(width: 0, height: 10)
        container.translatesAutoresizingMaskIntoConstraints = false

        // Error icon using SF Symbol
        let iconView = UIImageView(image: UIImage(systemName: "exclamationmark.triangle.fill"))
        iconView.tintColor = .systemOrange
        iconView.contentMode = .scaleAspectFit
        iconView.translatesAutoresizingMaskIntoConstraints = false

        // Error title
        let titleLabel = UILabel()
        titleLabel.text = "Unable to Record"
        titleLabel.font = UIFont.systemFont(ofSize: 20, weight: .semibold)
        titleLabel.textColor = .label
        titleLabel.textAlignment = .center
        titleLabel.translatesAutoresizingMaskIntoConstraints = false

        // Error message - customize based on error type
        let messageLabel = UILabel()
        let errorMessage: String
        if let transcriptionError = error as? TranscriptionError {
            switch transcriptionError {
            case .permissionDenied:
                errorMessage = "Open the SottoVoce app and grant microphone permission in Settings."
            case .modelNotLoaded:
                errorMessage = "Open the SottoVoce app, go to Settings → Voice Input, and download the AI model."
            case .unsupportedLanguage(let lang):
                errorMessage = "The language '\(lang)' is not supported."
            default:
                errorMessage = error.localizedDescription
            }
        } else {
            errorMessage = error.localizedDescription
        }
        messageLabel.text = errorMessage
        messageLabel.font = UIFont.systemFont(ofSize: 15)
        messageLabel.textColor = .secondaryLabel
        messageLabel.textAlignment = .center
        messageLabel.numberOfLines = 0
        messageLabel.translatesAutoresizingMaskIntoConstraints = false

        // Dismiss button
        var buttonConfig = UIButton.Configuration.filled()
        buttonConfig.title = "OK"
        buttonConfig.baseBackgroundColor = .systemBlue
        buttonConfig.cornerStyle = .medium
        buttonConfig.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 24, bottom: 12, trailing: 24)

        let dismissButton = UIButton(configuration: buttonConfig)
        dismissButton.translatesAutoresizingMaskIntoConstraints = false
        dismissButton.addTarget(self, action: #selector(dismissErrorOverlay), for: .touchUpInside)

        // Add subviews
        container.addSubview(iconView)
        container.addSubview(titleLabel)
        container.addSubview(messageLabel)
        container.addSubview(dismissButton)
        overlay.addSubview(container)
        addSubview(overlay)

        // Layout constraints
        NSLayoutConstraint.activate([
            container.centerXAnchor.constraint(equalTo: overlay.centerXAnchor),
            container.centerYAnchor.constraint(equalTo: overlay.centerYAnchor),
            container.widthAnchor.constraint(equalTo: overlay.widthAnchor, multiplier: 0.85),

            iconView.topAnchor.constraint(equalTo: container.topAnchor, constant: 24),
            iconView.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            iconView.widthAnchor.constraint(equalToConstant: 48),
            iconView.heightAnchor.constraint(equalToConstant: 48),

            titleLabel.topAnchor.constraint(equalTo: iconView.bottomAnchor, constant: 16),
            titleLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 24),
            titleLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -24),

            messageLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 12),
            messageLabel.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 24),
            messageLabel.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -24),

            dismissButton.topAnchor.constraint(equalTo: messageLabel.bottomAnchor, constant: 24),
            dismissButton.centerXAnchor.constraint(equalTo: container.centerXAnchor),
            dismissButton.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -24)
        ])

        errorOverlay = overlay

    }

    @objc private func dismissErrorOverlay() {
        errorOverlay?.removeFromSuperview()
        errorOverlay = nil
    }

}
