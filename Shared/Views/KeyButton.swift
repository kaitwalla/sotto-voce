import UIKit

/// Protocol for haptic feedback generators (for testing)
protocol HapticGeneratorProtocol {
    func impactOccurred()
}

/// Make UIImpactFeedbackGenerator conform to protocol
extension UIImpactFeedbackGenerator: HapticGeneratorProtocol {}

/// A custom UIView representing a single keyboard key
class KeyButton: UIView {

    // MARK: - Properties

    let label: String
    let output: String
    let alternates: [String]
    let isModifier: Bool

    var currentLabel: String { label }
    var isActive: Bool = false {
        didSet {
            updateActiveState()
        }
    }

    var hapticEnabled: Bool = true
    var hapticGenerator: Any? // UIImpactFeedbackGenerator or mock for testing

    // Double-tap tracking
    private var lastTapTime: TimeInterval = 0
    private let doubleTapThreshold: TimeInterval = 0.3

    // Callbacks
    var onTap: ((String) -> Void)?
    var onDoubleTap: ((String) -> Void)?
    var onLongPress: (([String]) -> Void)?

    // UI Elements
    private var labelView: UILabel!
    private var normalBackgroundColor: UIColor!
    private var highlightedBackgroundColor: UIColor!

    // Gestures
    private var tapGesture: UITapGestureRecognizer!
    private var longPressGesture: UILongPressGestureRecognizer!

    // MARK: - Initialization

    init(
        label: String,
        output: String,
        frame: CGRect,
        alternates: [String] = [],
        isModifier: Bool = false
    ) {
        self.label = label
        self.output = output
        self.alternates = alternates
        self.isModifier = isModifier

        super.init(frame: frame)

        setupUI()
        setupGestures()
        setupAccessibility()
        setupHaptics()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    // MARK: - Setup

    private func setupUI() {
        // Enable user interaction
        isUserInteractionEnabled = true

        // Background styling
        if isModifier {
            normalBackgroundColor = UIColor.systemGray4
        } else {
            normalBackgroundColor = UIColor.systemBackground
        }
        highlightedBackgroundColor = UIColor.systemGray5

        backgroundColor = normalBackgroundColor
        layer.cornerRadius = 5
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOffset = CGSize(width: 0, height: 1)
        layer.shadowOpacity = 0.2
        layer.shadowRadius = 0.5

        // Label
        labelView = UILabel()
        labelView.text = label
        labelView.textAlignment = .center

        // Use larger font for emoji and adjust font for better rendering
        let fontSize: CGFloat = label.count == 1 && label.unicodeScalars.first?.properties.isEmoji == true ? 24 : 20
        labelView.font = UIFont.systemFont(ofSize: fontSize, weight: isModifier ? .medium : .regular)
        labelView.textColor = .label
        labelView.adjustsFontSizeToFitWidth = true
        labelView.minimumScaleFactor = 0.5
        labelView.isUserInteractionEnabled = false  // Important: label should not block touches
        labelView.translatesAutoresizingMaskIntoConstraints = false

        addSubview(labelView)

        NSLayoutConstraint.activate([
            labelView.centerXAnchor.constraint(equalTo: centerXAnchor),
            labelView.centerYAnchor.constraint(equalTo: centerYAnchor)
        ])
    }

    private func setupGestures() {
        // Tap gesture
        tapGesture = UITapGestureRecognizer(target: self, action: #selector(handleTap))
        addGestureRecognizer(tapGesture)

        // Long press gesture (only if alternates exist)
        if !alternates.isEmpty {
            longPressGesture = UILongPressGestureRecognizer(target: self, action: #selector(handleLongPress))
            longPressGesture.minimumPressDuration = 0.5
            addGestureRecognizer(longPressGesture)
        }

        // Touch feedback is handled via touchesBegan/touchesEnded override
    }

    private func setupAccessibility() {
        isAccessibilityElement = true
        accessibilityLabel = label
        accessibilityTraits = .button
    }

    private func setupHaptics() {
        if #available(iOS 13.0, *) {
            let generator = UIImpactFeedbackGenerator(style: .light)
            generator.prepare()
            hapticGenerator = generator
        }
    }

    // MARK: - Gesture Handlers

    @objc func handleTap() {
        triggerHaptic()

        if isModifier {
            // Toggle modifier state
            isActive.toggle()
            onTap?(output)
            return
        }

        // Check for double-tap
        let currentTime = Date().timeIntervalSince1970
        let timeSinceLastTap = currentTime - lastTapTime

        if timeSinceLastTap < doubleTapThreshold && onDoubleTap != nil {
            // Double tap detected
            onDoubleTap?(output)
            lastTapTime = 0 // Reset to prevent triple-tap
        } else {
            // Single tap
            onTap?(output)
            lastTapTime = currentTime
        }
    }

    @objc func handleLongPress() {
        guard !alternates.isEmpty else { return }
        triggerHaptic()
        onLongPress?(alternates)
    }

    // MARK: - Touch Feedback

    @objc private func touchDown() {
        setHighlighted(true)
    }

    @objc private func touchUp() {
        setHighlighted(false)
    }

    func setHighlighted(_ highlighted: Bool) {
        UIView.animate(withDuration: 0.1) {
            self.backgroundColor = highlighted ? self.highlightedBackgroundColor : self.normalBackgroundColor
            self.transform = highlighted ? CGAffineTransform(scaleX: 0.95, y: 0.95) : .identity
        }
    }

    // MARK: - Haptic Feedback

    private func triggerHaptic() {
        guard hapticEnabled else { return }

        if let generator = hapticGenerator as? HapticGeneratorProtocol {
            generator.impactOccurred()
        }
    }

    // MARK: - Modifier State

    private func updateActiveState() {
        if isActive {
            layer.borderColor = UIColor.systemBlue.cgColor
            layer.borderWidth = 2
            backgroundColor = UIColor.systemBlue.withAlphaComponent(0.2)
        } else {
            layer.borderWidth = 0
            backgroundColor = normalBackgroundColor
        }
    }

    // MARK: - UIControl-like behavior

    private func addTarget(_ target: Any?, action: Selector, for events: Set<TouchEvent>) {
        // Implement touch tracking for visual feedback
        // This is a simplified version - in production, we'd use full UIControl pattern
    }

    enum TouchEvent {
        case touchDown
        case touchUpInside
        case touchUpOutside
        case touchCancel
    }
}

// MARK: - Touch Tracking

extension KeyButton {
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesBegan(touches, with: event)
        touchDown()
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesEnded(touches, with: event)
        touchUp()
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        super.touchesCancelled(touches, with: event)
        touchUp()
    }
}
