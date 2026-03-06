import UIKit

class KeyboardViewController: UIInputViewController {
    private var placeholderLabel: UILabel!

    override func viewDidLoad() {
        super.viewDidLoad()

        setupUI()
    }

    private func setupUI() {
        view.backgroundColor = .systemGray5

        // Add next keyboard button (required by Apple)
        if self.needsInputModeSwitchKey {
            let nextKeyboardButton = UIButton(type: .system)
            nextKeyboardButton.setTitle("🌐", for: .normal)
            nextKeyboardButton.titleLabel?.font = .systemFont(ofSize: 24)
            nextKeyboardButton.translatesAutoresizingMaskIntoConstraints = false
            nextKeyboardButton.addTarget(self, action: #selector(handleInputModeList(from:with:)), for: .allTouchEvents)
            view.addSubview(nextKeyboardButton)

            NSLayoutConstraint.activate([
                nextKeyboardButton.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 8),
                nextKeyboardButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -8),
                nextKeyboardButton.widthAnchor.constraint(equalToConstant: 44),
                nextKeyboardButton.heightAnchor.constraint(equalToConstant: 44)
            ])
        }

        placeholderLabel = UILabel()
        placeholderLabel.text = "SottoVoce Keyboard"
        placeholderLabel.textAlignment = .center
        placeholderLabel.textColor = .label
        placeholderLabel.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(placeholderLabel)

        NSLayoutConstraint.activate([
            placeholderLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            placeholderLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    override func textWillChange(_ textInput: UITextInput?) {
        // The app is about to change the document's contents
    }

    override func textDidChange(_ textInput: UITextInput?) {
        // The app has changed the document's contents
    }
}
