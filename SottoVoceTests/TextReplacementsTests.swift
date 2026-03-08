import XCTest
@testable import SottoVoce

final class TextReplacementsTests: XCTestCase {

    // MARK: - Creation Tests

    func testCreateLiteralTextReplacement() {
        // Given/When
        let replacement = TextReplacement(
            pattern: "btw",
            replacement: "by the way",
            isRegex: false
        )

        // Then
        XCTAssertEqual(replacement.pattern, "btw")
        XCTAssertEqual(replacement.replacement, "by the way")
        XCTAssertFalse(replacement.isRegex)
        XCTAssertTrue(replacement.isValid)
    }

    func testCreateRegexTextReplacement() {
        // Given/When
        let replacement = TextReplacement(
            pattern: "\\d+",
            replacement: "NUMBER",
            isRegex: true
        )

        // Then
        XCTAssertEqual(replacement.pattern, "\\d+")
        XCTAssertEqual(replacement.replacement, "NUMBER")
        XCTAssertTrue(replacement.isRegex)
        XCTAssertTrue(replacement.isValid)
    }

    // MARK: - Validation Tests

    func testEmptyPatternIsInvalid() {
        // Given
        let replacement = TextReplacement(
            pattern: "",
            replacement: "something",
            isRegex: false
        )

        // Then
        XCTAssertFalse(replacement.isValid)
    }

    func testWhitespaceOnlyPatternIsInvalid() {
        // Given
        let replacement = TextReplacement(
            pattern: "   ",
            replacement: "something",
            isRegex: false
        )

        // Then
        XCTAssertFalse(replacement.isValid)
    }

    func testValidLiteralReplacementIsValid() {
        // Given
        let replacement = TextReplacement(
            pattern: "hello",
            replacement: "hi",
            isRegex: false
        )

        // Then
        XCTAssertTrue(replacement.isValid)
    }

    func testValidRegexPatternIsValid() {
        // Given
        let validPatterns = [
            "\\d+",              // digits
            "[a-z]+",            // lowercase letters
            "\\w+@\\w+\\.\\w+",  // simple email pattern
            "(foo|bar)",         // alternation
            "test\\s*",          // optional whitespace
        ]

        for pattern in validPatterns {
            let replacement = TextReplacement(
                pattern: pattern,
                replacement: "replacement",
                isRegex: true
            )

            // Then
            XCTAssertTrue(replacement.isValid, "Pattern '\(pattern)' should be valid")
        }
    }

    func testInvalidRegexPatternIsInvalid() {
        // Given
        let invalidPatterns = [
            "[",                 // unclosed bracket
            "(",                 // unclosed parenthesis
            "*",                 // nothing to repeat
            "(?P<invalid)",      // invalid group syntax
            "\\k",               // invalid escape
        ]

        for pattern in invalidPatterns {
            let replacement = TextReplacement(
                pattern: pattern,
                replacement: "replacement",
                isRegex: true
            )

            // Then
            XCTAssertFalse(replacement.isValid, "Pattern '\(pattern)' should be invalid")
        }
    }

    // MARK: - Equality Tests

    func testTextReplacementsAreEqual() {
        // Given
        let id = UUID()
        let replacement1 = TextReplacement(
            id: id,
            pattern: "btw",
            replacement: "by the way",
            isRegex: false
        )
        let replacement2 = TextReplacement(
            id: id,
            pattern: "btw",
            replacement: "by the way",
            isRegex: false
        )

        // Then
        XCTAssertEqual(replacement1, replacement2)
    }

    func testTextReplacementsWithDifferentIDsAreNotEqual() {
        // Given
        let replacement1 = TextReplacement(
            pattern: "btw",
            replacement: "by the way",
            isRegex: false
        )
        let replacement2 = TextReplacement(
            pattern: "btw",
            replacement: "by the way",
            isRegex: false
        )

        // Then
        XCTAssertNotEqual(replacement1, replacement2, "Different IDs should make them unequal")
    }

    // MARK: - Codable Tests

    func testTextReplacementEncodesToJSON() throws {
        // Given
        let replacement = TextReplacement(
            pattern: "btw",
            replacement: "by the way",
            isRegex: false
        )

        // When
        let data = try JSONEncoder().encode(replacement)

        // Then
        XCTAssertFalse(data.isEmpty)

        let decoded = try JSONDecoder().decode(TextReplacement.self, from: data)
        XCTAssertEqual(decoded.pattern, "btw")
        XCTAssertEqual(decoded.replacement, "by the way")
        XCTAssertFalse(decoded.isRegex)
    }

    func testTextReplacementArrayEncodesToJSON() throws {
        // Given
        let replacements = [
            TextReplacement(pattern: "btw", replacement: "by the way"),
            TextReplacement(pattern: "thx", replacement: "thanks"),
            TextReplacement(pattern: "\\d+", replacement: "NUM", isRegex: true)
        ]

        // When
        let data = try JSONEncoder().encode(replacements)
        let decoded = try JSONDecoder().decode([TextReplacement].self, from: data)

        // Then
        XCTAssertEqual(decoded.count, 3)
        XCTAssertEqual(decoded[0].pattern, "btw")
        XCTAssertEqual(decoded[1].pattern, "thx")
        XCTAssertEqual(decoded[2].pattern, "\\d+")
        XCTAssertTrue(decoded[2].isRegex)
    }

    // MARK: - Persistence Tests

    func testTextReplacementsPersistedInProfile() {
        // Given
        let profileManager = ProfileManager(suiteName: "TestTextReplacements")
        profileManager.deleteAllProfiles()
        defer {
            profileManager.deleteAllProfiles()
            UserDefaults(suiteName: "TestTextReplacements")?.removePersistentDomain(forName: "TestTextReplacements")
        }

        var profile = TranscriptionProfile(name: "Test")
        profile.textReplacements = [
            TextReplacement(pattern: "btw", replacement: "by the way"),
            TextReplacement(pattern: "\\d+", replacement: "NUMBER", isRegex: true)
        ]

        // When
        profileManager.saveProfile(profile)

        // Then
        let loadedProfile = profileManager.getProfile(by: profile.id)
        XCTAssertEqual(loadedProfile?.textReplacements.count, 2)
        XCTAssertEqual(loadedProfile?.textReplacements[0].pattern, "btw")
        XCTAssertEqual(loadedProfile?.textReplacements[1].pattern, "\\d+")
        XCTAssertTrue(loadedProfile?.textReplacements[1].isRegex ?? false)
    }

    // MARK: - Edge Cases

    func testEmptyReplacementStringIsAllowed() {
        // Given - empty replacement means "delete the pattern"
        let replacement = TextReplacement(
            pattern: "delete me",
            replacement: "",
            isRegex: false
        )

        // Then
        XCTAssertTrue(replacement.isValid, "Empty replacement string should be valid")
    }

    func testReplacementWithSpecialCharacters() {
        // Given
        let replacement = TextReplacement(
            pattern: ":)",
            replacement: "😊",
            isRegex: false
        )

        // Then
        XCTAssertTrue(replacement.isValid)
        XCTAssertEqual(replacement.pattern, ":)")
        XCTAssertEqual(replacement.replacement, "😊")
    }

    func testRegexPatternWithBackslashes() {
        // Given
        let replacement = TextReplacement(
            pattern: "\\bword\\b",
            replacement: "WORD",
            isRegex: true
        )

        // Then
        XCTAssertTrue(replacement.isValid)
    }

    // MARK: - CRUD Operations

    func testAddTextReplacement() {
        // Given
        var replacements: [TextReplacement] = []
        let newReplacement = TextReplacement(pattern: "btw", replacement: "by the way")

        // When
        replacements.append(newReplacement)

        // Then
        XCTAssertEqual(replacements.count, 1)
        XCTAssertEqual(replacements[0].pattern, "btw")
    }

    func testRemoveTextReplacement() {
        // Given
        var replacements = [
            TextReplacement(pattern: "btw", replacement: "by the way"),
            TextReplacement(pattern: "thx", replacement: "thanks")
        ]
        let idToRemove = replacements[0].id

        // When
        replacements.removeAll(where: { $0.id == idToRemove })

        // Then
        XCTAssertEqual(replacements.count, 1)
        XCTAssertEqual(replacements[0].pattern, "thx")
    }

    func testUpdateTextReplacement() {
        // Given
        var replacements = [
            TextReplacement(pattern: "btw", replacement: "by the way")
        ]
        let idToUpdate = replacements[0].id

        // When
        if let index = replacements.firstIndex(where: { $0.id == idToUpdate }) {
            replacements[index] = TextReplacement(
                id: idToUpdate,
                pattern: "btw",
                replacement: "between",
                isRegex: false
            )
        }

        // Then
        XCTAssertEqual(replacements[0].replacement, "between")
    }
}
