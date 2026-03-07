import UIKit

class KeyboardViewController: UIInputViewController {
    private var keyboardContainer: KeyboardContainerView!
    private var heightConstraint: NSLayoutConstraint?

    // Override to hide the keyboard switcher button in the system bar
    // We provide our own globe button in the toolbar
    override var needsInputModeSwitchKey: Bool {
        return false
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        setupKeyboard()
        updateHeight()

        // Hide the autocorrection/suggestion bar at the top
        if responds(to: #selector(getter: inputAssistantItem)) {
            inputAssistantItem.leadingBarButtonGroups = []
            inputAssistantItem.trailingBarButtonGroups = []
        }
    }

    private func updateHeight() {
        // Calculate the height needed for the keyboard
        // Letters: 5 rows (smart keys, QWERTY top/middle/bottom, toolbar)
        // Numbers/Symbols: 4 rows (numbers, symbols, punctuation, toolbar)
        let keyHeight: CGFloat = traitCollection.horizontalSizeClass == .regular ? 55 : 42
        let rowSpacing: CGFloat = 8
        let verticalMargin: CGFloat = 4

        // Use 5 rows for letters layout (includes smart keys)
        let totalHeight = (keyHeight * 5) + (rowSpacing * 4) + (verticalMargin * 2)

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

    private func setupKeyboard() {
        view.backgroundColor = .systemGray6

        // Create keyboard container with default layout
        keyboardContainer = KeyboardContainerView(layout: .default)
        keyboardContainer.textDocumentProxy = self.textDocumentProxy
        keyboardContainer.keyboardViewController = self
        keyboardContainer.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(keyboardContainer)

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
