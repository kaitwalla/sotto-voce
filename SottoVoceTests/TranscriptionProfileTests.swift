import XCTest
@testable import SottoVoce

final class TranscriptionProfileTests: XCTestCase {

    // MARK: - Codable Tests

    func testTranscriptionProfileEncodesDecodesToJSON() throws {
        // Given
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Test Profile",
            capitalizationStyle: .sentences,
            punctuationStyle: .standard,
            lineBreakStyle: .preserve,
            codeFormatting: true,
            customWords: ["Xcode", "SwiftUI"],
            textReplacements: [
                TextReplacement(pattern: "btw", replacement: "by the way", isRegex: false)
            ]
        )

        // When
        let encoder = JSONEncoder()
        let data = try encoder.encode(profile)
        let decoder = JSONDecoder()
        let decodedProfile = try decoder.decode(TranscriptionProfile.self, from: data)

        // Then
        XCTAssertEqual(profile.id, decodedProfile.id)
        XCTAssertEqual(profile.name, decodedProfile.name)
        XCTAssertEqual(profile.capitalizationStyle, decodedProfile.capitalizationStyle)
        XCTAssertEqual(profile.punctuationStyle, decodedProfile.punctuationStyle)
        XCTAssertEqual(profile.lineBreakStyle, decodedProfile.lineBreakStyle)
        XCTAssertEqual(profile.codeFormatting, decodedProfile.codeFormatting)
        XCTAssertEqual(profile.customWords, decodedProfile.customWords)
        XCTAssertEqual(profile.textReplacements, decodedProfile.textReplacements)
    }

    // MARK: - Default Profile Tests

    func testDefaultProfileHasExpectedValues() {
        // When
        let profile = TranscriptionProfile.default

        // Then
        XCTAssertEqual(profile.name, "Default")
        XCTAssertEqual(profile.capitalizationStyle, .sentences)
        XCTAssertEqual(profile.punctuationStyle, .standard)
        XCTAssertEqual(profile.lineBreakStyle, .preserve)
        XCTAssertEqual(profile.codeFormatting, false)
        XCTAssertTrue(profile.customWords.isEmpty)
        XCTAssertTrue(profile.textReplacements.isEmpty)
    }

    // MARK: - Validation Tests

    func testProfileValidationCatchesInvalidData() {
        // Given - empty name
        var profile = TranscriptionProfile.default
        profile.name = ""

        // Then
        XCTAssertFalse(profile.isValid)

        // Given - valid name
        profile.name = "Valid Name"

        // Then
        XCTAssertTrue(profile.isValid)
    }

    func testProfileWithWhitespaceOnlyNameIsInvalid() {
        // Given
        var profile = TranscriptionProfile.default
        profile.name = "   "

        // Then
        XCTAssertFalse(profile.isValid)
    }
}
