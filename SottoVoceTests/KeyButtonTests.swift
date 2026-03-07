import XCTest
@testable import SottoVoce

/// Tests for the KeyButton UIView component
class KeyButtonTests: XCTestCase {

    var keyButton: KeyButton!

    override func setUp() {
        super.setUp()
        // Create a standard key button for testing
        keyButton = KeyButton(
            label: "A",
            output: "a",
            frame: CGRect(x: 0, y: 0, width: 50, height: 42)
        )
    }

    override func tearDown() {
        keyButton = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testKeyButtonDisplaysCorrectLabel() {
        // Given: Button created with label "A"
        // Then: Label should be displayed
        XCTAssertEqual(keyButton.currentLabel, "A", "Key button should display the correct label")
    }

    func testKeyButtonStoresCorrectOutput() {
        // Given: Button created with output "a"
        // Then: Output should be stored
        XCTAssertEqual(keyButton.output, "a", "Key button should store the correct output")
    }

    func testKeyButtonHasCorrectFrame() {
        // Given: Button created with specific frame
        let expectedFrame = CGRect(x: 0, y: 0, width: 50, height: 42)

        // Then: Frame should match
        XCTAssertEqual(keyButton.frame, expectedFrame, "Key button should have the correct frame")
    }

    // MARK: - Tap Gesture Tests

    func testKeyButtonTriggersActionOnTap() {
        // Given: Button with tap action
        var tapped = false
        keyButton.onTap = { output in
            tapped = true
            XCTAssertEqual(output, "a", "Tap should provide correct output")
        }

        // When: Tap is triggered
        keyButton.simulateTap()

        // Then: Action should be called
        XCTAssertTrue(tapped, "Tap action should be triggered")
    }

    func testKeyButtonDoesNotCrashWithoutAction() {
        // Given: Button with no tap action
        keyButton.onTap = nil

        // When: Tap is triggered
        // Then: Should not crash
        XCTAssertNoThrow(keyButton.simulateTap())
    }

    // MARK: - Long Press Gesture Tests

    func testKeyButtonShowsAlternatesOnLongPress() {
        // Given: Button with alternates
        let buttonWithAlternates = KeyButton(
            label: "{",
            output: "{",
            frame: CGRect(x: 0, y: 0, width: 50, height: 42),
            alternates: ["}", "[", "]"]
        )

        var longPressDetected = false
        buttonWithAlternates.onLongPress = { alternates in
            longPressDetected = true
            XCTAssertEqual(alternates, ["}", "[", "]"], "Long press should provide alternates")
        }

        // When: Long press is triggered
        buttonWithAlternates.simulateLongPress()

        // Then: Long press action should be called
        XCTAssertTrue(longPressDetected, "Long press should be detected")
    }

    func testKeyButtonWithoutAlternatesDoesNotTriggerLongPress() {
        // Given: Button with no alternates
        var longPressTriggered = false
        keyButton.onLongPress = { _ in
            longPressTriggered = true
        }

        // When: Long press is attempted
        keyButton.simulateLongPress()

        // Then: Should not trigger (no alternates available)
        XCTAssertFalse(longPressTriggered, "Long press should not trigger without alternates")
    }

    // MARK: - Visual Feedback Tests

    func testKeyButtonHighlightsOnTouchDown() {
        // Given: Button in normal state
        let initialBackgroundColor = keyButton.backgroundColor

        // When: Touch down occurs
        keyButton.simulateTouchDown()

        // Then: Background should change (highlight)
        XCTAssertNotEqual(keyButton.backgroundColor, initialBackgroundColor, "Background should change on touch down")
    }

    func testKeyButtonResetsOnTouchUp() {
        // Given: Button in highlighted state
        keyButton.simulateTouchDown()
        let highlightedColor = keyButton.backgroundColor

        // When: Touch up occurs
        keyButton.simulateTouchUp()

        // Then: Background should reset
        XCTAssertNotEqual(keyButton.backgroundColor, highlightedColor, "Background should reset on touch up")
    }

    // MARK: - Haptic Feedback Tests

    func testKeyButtonTriggersHapticOnTap() {
        // Given: Button with haptic enabled
        keyButton.hapticEnabled = true
        var hapticTriggered = false

        // Inject haptic generator mock
        keyButton.hapticGenerator = MockHapticGenerator {
            hapticTriggered = true
        }

        // When: Tap occurs
        keyButton.simulateTap()

        // Then: Haptic should be triggered
        XCTAssertTrue(hapticTriggered, "Haptic feedback should be triggered on tap")
    }

    func testKeyButtonDoesNotTriggerHapticWhenDisabled() {
        // Given: Button with haptic disabled
        keyButton.hapticEnabled = false
        var hapticTriggered = false

        keyButton.hapticGenerator = MockHapticGenerator {
            hapticTriggered = true
        }

        // When: Tap occurs
        keyButton.simulateTap()

        // Then: Haptic should NOT be triggered
        XCTAssertFalse(hapticTriggered, "Haptic feedback should not trigger when disabled")
    }

    // MARK: - Modifier Key Tests

    func testModifierKeyHasDifferentStyling() {
        // Given: Modifier key (like Ctrl)
        let modifierKey = KeyButton(
            label: "Ctrl",
            output: "",
            frame: CGRect(x: 0, y: 0, width: 50, height: 42),
            isModifier: true
        )

        // Then: Should have different visual style
        XCTAssertNotEqual(modifierKey.backgroundColor, keyButton.backgroundColor, "Modifier keys should have different background color")
    }

    func testModifierKeyCanBeToggled() {
        // Given: Modifier key
        let modifierKey = KeyButton(
            label: "Ctrl",
            output: "",
            frame: CGRect(x: 0, y: 0, width: 50, height: 42),
            isModifier: true
        )

        // When: Toggled on
        modifierKey.isActive = true

        // Then: Should show active state
        XCTAssertTrue(modifierKey.isActive, "Modifier should be active")
        XCTAssertNotNil(modifierKey.layer.borderWidth, "Active modifier should have border")

        // When: Toggled off
        modifierKey.isActive = false

        // Then: Should return to normal state
        XCTAssertFalse(modifierKey.isActive, "Modifier should be inactive")
    }

    // MARK: - Accessibility Tests

    func testKeyButtonHasAccessibilityLabel() {
        // Given: Key button
        // Then: Should have accessibility label
        XCTAssertEqual(keyButton.accessibilityLabel, "A", "Should have accessibility label matching key label")
    }

    func testKeyButtonIsAccessibilityElement() {
        // Given: Key button
        // Then: Should be an accessibility element
        XCTAssertTrue(keyButton.isAccessibilityElement, "Key button should be an accessibility element")
    }

    func testKeyButtonHasButtonTrait() {
        // Given: Key button
        // Then: Should have button accessibility trait
        XCTAssertTrue(keyButton.accessibilityTraits.contains(.button), "Should have button trait")
    }
}

// MARK: - Test Helpers

/// Mock haptic generator for testing
class MockHapticGenerator: HapticGeneratorProtocol {
    let onImpact: () -> Void

    init(onImpact: @escaping () -> Void) {
        self.onImpact = onImpact
    }

    func impactOccurred() {
        onImpact()
    }
}

/// Extension to simulate user interactions for testing
extension KeyButton {
    func simulateTap() {
        // Simulate the tap gesture
        self.handleTap()
    }

    func simulateLongPress() {
        // Simulate the long press gesture
        self.handleLongPress()
    }

    func simulateTouchDown() {
        // Simulate touch beginning
        self.setHighlighted(true)
    }

    func simulateTouchUp() {
        // Simulate touch ending
        self.setHighlighted(false)
    }
}
