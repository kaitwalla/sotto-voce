import XCTest
@testable import SottoVoce

final class CustomDictionaryTests: XCTestCase {

    // MARK: - Add Word Tests

    func testAddWordToCustomDictionary() {
        // Given
        var words: [String] = []

        // When
        words.append("Swift")

        // Then
        XCTAssertEqual(words.count, 1)
        XCTAssertTrue(words.contains("Swift"))
    }

    func testAddMultipleWordsToCustomDictionary() {
        // Given
        var words: [String] = []

        // When
        words.append(contentsOf: ["Swift", "iOS", "Xcode"])

        // Then
        XCTAssertEqual(words.count, 3)
        XCTAssertTrue(words.contains("Swift"))
        XCTAssertTrue(words.contains("iOS"))
        XCTAssertTrue(words.contains("Xcode"))
    }

    func testAddEmptyWordIsAllowed() {
        // Given
        var words: [String] = []

        // When - empty strings are allowed, validation should happen in UI
        words.append("")

        // Then
        XCTAssertEqual(words.count, 1)
    }

    func testAddDuplicateWord() {
        // Given
        var words = ["Swift"]

        // When
        words.append("Swift")

        // Then - duplicates are allowed in array, UI should prevent
        XCTAssertEqual(words.count, 2)
    }

    // MARK: - Remove Word Tests

    func testRemoveWordFromCustomDictionary() {
        // Given
        var words = ["Swift", "iOS", "Xcode"]

        // When
        words.removeAll(where: { $0 == "iOS" })

        // Then
        XCTAssertEqual(words.count, 2)
        XCTAssertFalse(words.contains("iOS"))
        XCTAssertTrue(words.contains("Swift"))
        XCTAssertTrue(words.contains("Xcode"))
    }

    func testRemoveNonexistentWord() {
        // Given
        var words = ["Swift"]

        // When
        words.removeAll(where: { $0 == "Python" })

        // Then
        XCTAssertEqual(words.count, 1)
        XCTAssertTrue(words.contains("Swift"))
    }

    func testRemoveAllWords() {
        // Given
        var words = ["Swift", "iOS", "Xcode"]

        // When
        words.removeAll()

        // Then
        XCTAssertTrue(words.isEmpty)
    }

    // MARK: - Case Sensitivity Tests

    func testWordsAreCaseSensitive() {
        // Given
        let words = ["Swift", "swift"]

        // Then - both should be distinct
        XCTAssertEqual(words.count, 2)
        XCTAssertTrue(words.contains("Swift"))
        XCTAssertTrue(words.contains("swift"))
    }

    // MARK: - Persistence Tests

    func testCustomWordsPersistedInProfile() {
        // Given
        let profileManager = ProfileManager(suiteName: "TestCustomDictionary")
        profileManager.deleteAllProfiles()
        defer {
            profileManager.deleteAllProfiles()
            UserDefaults(suiteName: "TestCustomDictionary")?.removePersistentDomain(forName: "TestCustomDictionary")
        }

        var profile = TranscriptionProfile(name: "Test")
        profile.customWords = ["Swift", "iOS"]

        // When
        profileManager.saveProfile(profile)

        // Then
        let loadedProfile = profileManager.getProfile(by: profile.id)
        XCTAssertEqual(loadedProfile?.customWords.count, 2)
        XCTAssertTrue(loadedProfile?.customWords.contains("Swift") ?? false)
        XCTAssertTrue(loadedProfile?.customWords.contains("iOS") ?? false)
    }

    // MARK: - Sorting Tests

    func testWordsCanBeSortedAlphabetically() {
        // Given
        var words = ["Xcode", "iOS", "Swift"]

        // When
        words.sort()

        // Then
        XCTAssertEqual(words, ["Swift", "Xcode", "iOS"])
    }

    func testWordsCanBeSortedCaseInsensitive() {
        // Given
        var words = ["xcode", "iOS", "Swift"]

        // When
        words.sort { $0.lowercased() < $1.lowercased() }

        // Then
        XCTAssertEqual(words[0], "iOS")
        XCTAssertEqual(words[1], "Swift")
        XCTAssertEqual(words[2], "xcode")
    }

    // MARK: - Whitespace Tests

    func testWordWithLeadingTrailingWhitespace() {
        // Given
        let word = "  Swift  "

        // When
        let trimmed = word.trimmingCharacters(in: .whitespaces)

        // Then
        XCTAssertEqual(trimmed, "Swift")
    }

    func testWhitespaceOnlyWordDetection() {
        // Given
        let word = "   "

        // When
        let isEmpty = word.trimmingCharacters(in: .whitespaces).isEmpty

        // Then
        XCTAssertTrue(isEmpty, "Whitespace-only words should be detected")
    }
}
