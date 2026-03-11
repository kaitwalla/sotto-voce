import UIKit
import GameController

class KeyboardViewController: UIInputViewController {
    private var keyboardContainer: KeyboardContainerView!
    private var heightConstraint: NSLayoutConstraint?
    private var isHardwareKeyboardConnected: Bool = false

    // Override to hide the keyboard switcher button in the system bar
    // We provide our own globe button in the toolbar
    override var needsInputModeSwitchKey: Bool {
        return false
    }

    override func viewDidLoad() {
        super.viewDidLoad()

        // Start preloading models in the background for faster first transcription
        ModelPreloader.shared.startPreloading()

        // Extend into safe area to cover top chrome
        if #available(iOS 11.0, *) {
            view.insetsLayoutMarginsFromSafeArea = false
        }

        // Detect hardware keyboard
        checkHardwareKeyboard()

        setupKeyboard()
        updateHeight()

        // Hide the autocorrection/suggestion bar at the top
        if responds(to: #selector(getter: inputAssistantItem)) {
            inputAssistantItem.leadingBarButtonGroups = []
            inputAssistantItem.trailingBarButtonGroups = []
        }

        // Listen for accessibility changes to update blur effect
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleReduceTransparencyChange),
            name: UIAccessibility.reduceTransparencyStatusDidChangeNotification,
            object: nil
        )

        // Listen for keyboard connection/disconnection
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleHardwareKeyboardChange),
            name: UIResponder.keyboardWillShowNotification,
            object: nil
        )
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleHardwareKeyboardChange),
            name: UIResponder.keyboardWillHideNotification,
            object: nil
        )
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    @objc private func handleReduceTransparencyChange() {
        // Rebuild keyboard with updated transparency settings
        view.subviews.forEach { $0.removeFromSuperview() }
        setupKeyboard()
    }

    @objc private func handleHardwareKeyboardChange() {
        let wasConnected = isHardwareKeyboardConnected
        checkHardwareKeyboard()

        if wasConnected != isHardwareKeyboardConnected {
            // Rebuild keyboard with new layout
            view.subviews.forEach { $0.removeFromSuperview() }
            setupKeyboard()
            updateHeight()
        }
    }

    private func checkHardwareKeyboard() {
        // Check if a hardware keyboard is connected using GCKeyboard (iOS 14+)
        if #available(iOS 14.0, *) {
            isHardwareKeyboardConnected = GCKeyboard.coalesced != nil
        } else {
            isHardwareKeyboardConnected = false
        }
    }

    private func updateHeight(forceFullHeight: Bool = false) {
        let keyHeight: CGFloat = traitCollection.horizontalSizeClass == .regular ? 55 : 42
        let rowSpacing: CGFloat = 8
        let verticalMargin: CGFloat = 4
        let topInset: CGFloat = 10  // Extra space at top to cover system chrome

        let totalHeight: CGFloat

        if isHardwareKeyboardConnected && !forceFullHeight {
            // Hardware keyboard mode: Only show smart keys row (slightly shorter)
            let smartKeyHeight = keyHeight * 0.85
            totalHeight = topInset + smartKeyHeight + (verticalMargin * 2)
        } else {
            // Regular mode OR recording mode: 5 rows (smart keys, QWERTY top/middle/bottom, toolbar)
            totalHeight = topInset + (keyHeight * 5) + (rowSpacing * 4) + (verticalMargin * 2)
        }

        // Remove old constraint if exists
        if let oldConstraint = heightConstraint {
            view.removeConstraint(oldConstraint)
        }

        // Create new height constraint
        let newConstraint = NSLayoutConstraint(
            item: view!,
            attribute: .height,
            relatedBy: .equal,
            toItem: nil,
            attribute: .notAnAttribute,
            multiplier: 1.0,
            constant: totalHeight
        )
        newConstraint.priority = .defaultHigh
        view.addConstraint(newConstraint)
        heightConstraint = newConstraint
    }

    override func viewWillTransition(to size: CGSize, with coordinator: UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        coordinator.animate(alongsideTransition: nil) { _ in
            self.updateHeight()
        }
    }

    private func handleRecordingStateChange(isRecording: Bool) {
        // When recording starts with hardware keyboard, expand to full height
        // When recording stops, return to compact height
        if isHardwareKeyboardConnected {
            updateHeight(forceFullHeight: isRecording)
        }
    }

    private func setupKeyboard() {
        // Check if user has reduced transparency enabled
        let reduceTransparency = UIAccessibility.isReduceTransparencyEnabled

        // Add blur effect to match iOS keyboard (Liquid Glass design in iOS 26+)
        let blurEffect: UIBlurEffect
        if #available(iOS 26.0, *) {
            if reduceTransparency {
                // Use thicker material when Reduce Liquid Glass is enabled
                blurEffect = UIBlurEffect(style: .systemThickMaterial)
            } else {
                // Use Liquid Glass material for iOS 26+
                blurEffect = UIBlurEffect(style: .systemUltraThinMaterial)
            }
        } else if #available(iOS 13.0, *) {
            blurEffect = UIBlurEffect(style: reduceTransparency ? .systemMaterial : .systemChromeMaterial)
        } else {
            blurEffect = UIBlurEffect(style: .extraLight)
        }

        let blurView = UIVisualEffectView(effect: blurEffect)
        blurView.translatesAutoresizingMaskIntoConstraints = false

        // Apply Liquid Glass opacity (20-40% for light, 10-30% for dark)
        // Or higher opacity if Reduce Liquid Glass Effects is enabled
        if #available(iOS 26.0, *) {
            if reduceTransparency {
                // Higher opacity (more opaque) when accessibility setting is on
                blurView.alpha = traitCollection.userInterfaceStyle == .dark ? 0.85 : 0.90
            } else {
                // Standard Liquid Glass opacity
                blurView.alpha = traitCollection.userInterfaceStyle == .dark ? 0.20 : 0.30
            }
        }

        view.insertSubview(blurView, at: 0)

        NSLayoutConstraint.activate([
            blurView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            blurView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            blurView.topAnchor.constraint(equalTo: view.topAnchor),
            blurView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Create keyboard container with default layout
        keyboardContainer = KeyboardContainerView(layout: .default)
        keyboardContainer.textDocumentProxy = self.textDocumentProxy
        keyboardContainer.keyboardViewController = self
        keyboardContainer.isHardwareKeyboardConnected = isHardwareKeyboardConnected
        keyboardContainer.onRecordingStateChanged = { [weak self] isRecording in
            self?.handleRecordingStateChange(isRecording: isRecording)
        }
        keyboardContainer.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(keyboardContainer)

        // Pin to view edges (not safe area) to extend under system chrome
        NSLayoutConstraint.activate([
            keyboardContainer.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            keyboardContainer.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            keyboardContainer.topAnchor.constraint(equalTo: view.topAnchor),
            keyboardContainer.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])

        // Force layout to happen immediately
        view.setNeedsLayout()
        view.layoutIfNeeded()
    }

    override func textWillChange(_ textInput: UITextInput?) {
        // The app is about to change the document's contents
    }

    override func textDidChange(_ textInput: UITextInput?) {
        // The app has changed the document's contents
    }
}

// MARK: - Keyboard Dismissal

extension UIInputViewController {
    func dismissKeyboard() {
        // In iOS, custom keyboards can't directly dismiss themselves
        // The closest we can do is request the input view to resign first responder
        // This signals to the app that the keyboard wants to be dismissed
        // Note: This may not work in all contexts, as the host app controls dismissal

        // Attempt to dismiss by requesting the text view to resign
        if let textInput = self.textDocumentProxy as? UIResponder {
            _ = textInput.resignFirstResponder()
        }

        // Alternative: We could also just do nothing - many keyboards don't implement dismiss
        // The user can always tap the keyboard switcher button or tap outside the field
    }
}
