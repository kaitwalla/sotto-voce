import XCTest
@testable import SottoVoce

/// Tests for the keyboard layout engine that calculates key positions
class KeyboardLayoutEngineTests: XCTestCase {

    var layoutEngine: KeyboardLayoutEngine!

    override func setUp() {
        super.setUp()
        layoutEngine = KeyboardLayoutEngine()
    }

    override func tearDown() {
        layoutEngine = nil
        super.tearDown()
    }

    // MARK: - iPhone Layout Tests

    func testGeneratesKeyPositionsForIPhoneCompactSize() {
        // Given: iPhone compact size (portrait)
        let containerSize = CGSize(width: 390, height: 216) // iPhone 14 Pro keyboard height
        let traitCollection = UITraitCollection(horizontalSizeClass: .compact)

        // When: Generate layout
        let layout = layoutEngine.generateLayout(
            containerSize: containerSize,
            traitCollection: traitCollection
        )

        // Then: Should have 5 rows: smart keys, QWERTY top/middle/bottom, toolbar
        XCTAssertEqual(layout.rows.count, 5, "Should have 5 rows: smart keys, QWERTY (3 rows), toolbar")
        XCTAssertFalse(layout.rows.isEmpty, "Layout should not be empty")

        // Verify smart keys row exists
        let smartKeysRow = layout.rows.first
        XCTAssertNotNil(smartKeysRow, "Smart keys row should exist")
        XCTAssertTrue(smartKeysRow!.keys.count > 0, "Smart keys row should have keys")
    }

    func testGeneratesKeyPositionsForIPhoneLandscape() {
        // Given: iPhone landscape (more horizontal space)
        let containerSize = CGSize(width: 844, height: 162)
        let traitCollection = UITraitCollection(horizontalSizeClass: .compact)

        // When: Generate layout
        let layout = layoutEngine.generateLayout(
            containerSize: containerSize,
            traitCollection: traitCollection
        )

        // Then: Keys should be wider
        XCTAssertEqual(layout.rows.count, 5, "Should have 5 rows in landscape")

        // Keys should utilize available width
        let firstRow = layout.rows.first!
        let totalKeyWidth = firstRow.keys.reduce(0) { $0 + $1.frame.width }
        XCTAssertGreaterThan(totalKeyWidth, 600, "Keys should span most of available width")
    }

    // MARK: - iPad Docked Layout Tests

    func testGeneratesKeyPositionsForIPadDocked() {
        // Given: iPad docked (regular size class, full width)
        let containerSize = CGSize(width: 1024, height: 264) // iPad Pro 11" docked
        let traitCollection = UITraitCollection(horizontalSizeClass: .regular)

        // When: Generate layout
        let layout = layoutEngine.generateLayout(
            containerSize: containerSize,
            traitCollection: traitCollection
        )

        // Then: Should have all rows
        XCTAssertEqual(layout.rows.count, 5, "Should have 5 rows on iPad")

        // Keys should be larger on iPad
        let firstKey = layout.rows[1].keys.first! // QWERTY row first key
        XCTAssertGreaterThan(firstKey.frame.width, 60, "iPad keys should be wider than iPhone")
        XCTAssertGreaterThan(firstKey.frame.height, 50, "iPad keys should be taller than iPhone")
    }

    // MARK: - iPad Floating Mode Tests

    func testGeneratesKeyPositionsForIPadFloating() {
        // Given: iPad floating mode (compact size, small container)
        let containerSize = CGSize(width: 320, height: 180) // Floating keyboard size
        let traitCollection = UITraitCollection(horizontalSizeClass: .compact)

        // When: Generate layout with floating mode flag
        let layout = layoutEngine.generateLayout(
            containerSize: containerSize,
            traitCollection: traitCollection,
            isFloating: true
        )

        // Then: Should use adaptive layout (fewer keys visible)
        XCTAssertEqual(layout.rows.count, 5, "Should have 5 rows in floating mode")

        // Smart keys row should have fewer keys in floating mode
        let smartKeysRow = layout.rows.first!
        XCTAssertLessThanOrEqual(smartKeysRow.keys.count, 6, "Should show fewer smart keys in floating mode")

        // Keys should be smaller but still tappable
        let firstKey = smartKeysRow.keys.first!
        XCTAssertGreaterThanOrEqual(firstKey.frame.width, 30, "Keys should be at least 30pt wide for tappability")
        XCTAssertGreaterThanOrEqual(firstKey.frame.height, 35, "Keys should be at least 35pt tall for tappability")
    }

    func testFloatingModeAdaptsKeyCount() {
        // Given: Very small floating keyboard
        let containerSize = CGSize(width: 280, height: 160)
        let traitCollection = UITraitCollection(horizontalSizeClass: .compact)

        // When: Generate layout
        let layout = layoutEngine.generateLayout(
            containerSize: containerSize,
            traitCollection: traitCollection,
            isFloating: true
        )

        // Then: Should reduce smart keys to fit
        let smartKeysRow = layout.rows.first!
        XCTAssertLessThanOrEqual(smartKeysRow.keys.count, 5, "Very small floating should show even fewer keys")
    }

    // MARK: - Trait Collection Changes

    func testLayoutAdaptsToTraitCollectionChanges() {
        // Given: Start with compact
        let compactTrait = UITraitCollection(horizontalSizeClass: .compact)
        let regularTrait = UITraitCollection(horizontalSizeClass: .regular)
        let containerSize = CGSize(width: 834, height: 264)

        // When: Generate for compact
        let compactLayout = layoutEngine.generateLayout(
            containerSize: containerSize,
            traitCollection: compactTrait
        )

        // When: Generate for regular
        let regularLayout = layoutEngine.generateLayout(
            containerSize: containerSize,
            traitCollection: regularTrait
        )

        // Then: Key heights should differ (iPad gets taller keys)
        let compactKeyHeight = compactLayout.rows[1].keys.first!.frame.height
        let regularKeyHeight = regularLayout.rows[1].keys.first!.frame.height

        XCTAssertNotEqual(compactKeyHeight, regularKeyHeight, "Key heights should differ between size classes")
        XCTAssertGreaterThan(regularKeyHeight, compactKeyHeight, "iPad (regular) keys should be taller")
    }

    // MARK: - Key Spacing and Margins

    func testKeyspacingIsConsistent() {
        // Given: Standard iPhone size
        let containerSize = CGSize(width: 390, height: 216)
        let traitCollection = UITraitCollection(horizontalSizeClass: .compact)

        // When: Generate layout
        let layout = layoutEngine.generateLayout(
            containerSize: containerSize,
            traitCollection: traitCollection
        )

        // Then: Keys in same row should have consistent spacing
        let qwertyRow = layout.rows[1]
        guard qwertyRow.keys.count >= 2 else {
            XCTFail("QWERTY row should have at least 2 keys")
            return
        }

        let spacing1 = qwertyRow.keys[1].frame.minX - qwertyRow.keys[0].frame.maxX
        let spacing2 = qwertyRow.keys[2].frame.minX - qwertyRow.keys[1].frame.maxX

        XCTAssertEqual(spacing1, spacing2, accuracy: 0.5, "Key spacing should be consistent")
    }

    func testLayoutIncludesMargins() {
        // Given: Standard size
        let containerSize = CGSize(width: 390, height: 216)
        let traitCollection = UITraitCollection(horizontalSizeClass: .compact)

        // When: Generate layout
        let layout = layoutEngine.generateLayout(
            containerSize: containerSize,
            traitCollection: traitCollection
        )

        // Then: First key should have left margin
        let firstKey = layout.rows.first!.keys.first!
        XCTAssertGreaterThan(firstKey.frame.minX, 0, "Should have left margin")

        // Last key should have right margin
        let lastKey = layout.rows.first!.keys.last!
        XCTAssertLessThan(lastKey.frame.maxX, containerSize.width, "Should have right margin")
    }
}
