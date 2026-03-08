import XCTest
import SwiftUI
@testable import SottoVoce

final class ProfileEditorViewTests: XCTestCase {
    var profileManager: ProfileManager!
    let testSuiteName = "TestProfileEditorView"

    override func setUp() {
        super.setUp()
        profileManager = ProfileManager(suiteName: testSuiteName)
        profileManager.deleteAllProfiles()
    }

    override func tearDown() {
        profileManager.deleteAllProfiles()
        UserDefaults(suiteName: testSuiteName)?.removePersistentDomain(forName: testSuiteName)
        super.tearDown()
    }

    // MARK: - Loading Tests

    func testProfileEditorLoadsExistingProfile() {
        // Given
        let profile = TranscriptionProfile(
            name: "Test Profile",
            capitalizationStyle: .allWords,
            punctuationStyle: .minimal,
            lineBreakStyle: .paragraph,
            codeFormatting: true,
            customWords: ["Swift", "iOS"],
            textReplacements: [TextReplacement(pattern: "btw", replacement: "by the way")]
        )
        profileManager.saveProfile(profile)

        // When
        let loadedProfile = profileManager.getProfile(by: profile.id)

        // Then
        XCTAssertNotNil(loadedProfile)
        XCTAssertEqual(loadedProfile?.name, "Test Profile")
        XCTAssertEqual(loadedProfile?.capitalizationStyle, .allWords)
        XCTAssertEqual(loadedProfile?.punctuationStyle, .minimal)
        XCTAssertEqual(loadedProfile?.lineBreakStyle, .paragraph)
        XCTAssertEqual(loadedProfile?.codeFormatting, true)
        XCTAssertEqual(loadedProfile?.customWords, ["Swift", "iOS"])
        XCTAssertEqual(loadedProfile?.textReplacements.count, 1)
    }

    func testProfileEditorCreatesNewProfile() {
        // Given - new profile with default values
        let newProfile = TranscriptionProfile(name: "New Profile")

        // When
        profileManager.saveProfile(newProfile)

        // Then
        let savedProfile = profileManager.getProfile(by: newProfile.id)
        XCTAssertNotNil(savedProfile)
        XCTAssertEqual(savedProfile?.name, "New Profile")
        XCTAssertEqual(savedProfile?.capitalizationStyle, .sentences)
        XCTAssertEqual(savedProfile?.punctuationStyle, .standard)
        XCTAssertEqual(savedProfile?.lineBreakStyle, .preserve)
        XCTAssertEqual(savedProfile?.codeFormatting, false)
        XCTAssertTrue(savedProfile?.customWords.isEmpty ?? false)
        XCTAssertTrue(savedProfile?.textReplacements.isEmpty ?? false)
    }

    // MARK: - Saving Tests

    func testSavingProfileNameChange() {
        // Given
        var profile = TranscriptionProfile(name: "Original Name")
        profileManager.saveProfile(profile)

        // When
        profile.name = "Updated Name"
        profileManager.updateProfile(profile)

        // Then
        let updatedProfile = profileManager.getProfile(by: profile.id)
        XCTAssertEqual(updatedProfile?.name, "Updated Name")
    }

    func testSavingFormattingOptionsUpdatesProfile() {
        // Given
        var profile = TranscriptionProfile(name: "Test")
        profileManager.saveProfile(profile)

        // When
        profile.capitalizationStyle = .uppercase
        profile.punctuationStyle = .none
        profile.lineBreakStyle = .remove
        profile.codeFormatting = true
        profileManager.updateProfile(profile)

        // Then
        let updatedProfile = profileManager.getProfile(by: profile.id)
        XCTAssertEqual(updatedProfile?.capitalizationStyle, .uppercase)
        XCTAssertEqual(updatedProfile?.punctuationStyle, .none)
        XCTAssertEqual(updatedProfile?.lineBreakStyle, .remove)
        XCTAssertEqual(updatedProfile?.codeFormatting, true)
    }

    func testCancelDiscardChanges() {
        // Given
        let originalProfile = TranscriptionProfile(name: "Original")
        profileManager.saveProfile(originalProfile)

        // When - simulate editing but not saving
        var editedProfile = originalProfile
        editedProfile.name = "Modified"
        // Don't call updateProfile

        // Then - original should remain unchanged
        let unchangedProfile = profileManager.getProfile(by: originalProfile.id)
        XCTAssertEqual(unchangedProfile?.name, "Original")
    }

    // MARK: - Validation Tests

    func testEmptyProfileNameValidation() {
        // Given
        let profile = TranscriptionProfile(name: "")

        // Then
        XCTAssertFalse(profile.isValid, "Profile with empty name should be invalid")
    }

    func testWhitespaceOnlyProfileNameValidation() {
        // Given
        let profile = TranscriptionProfile(name: "   ")

        // Then
        XCTAssertFalse(profile.isValid, "Profile with whitespace-only name should be invalid")
    }

    func testValidProfileName() {
        // Given
        let profile = TranscriptionProfile(name: "Valid Name")

        // Then
        XCTAssertTrue(profile.isValid, "Profile with valid name should be valid")
    }

    // MARK: - Integration Tests

    func testFullEditCycleUpdatesProfile() {
        // Given
        var profile = TranscriptionProfile(name: "Work")
        profileManager.saveProfile(profile)

        // When - simulate full edit cycle
        profile.name = "Work Profile"
        profile.capitalizationStyle = .sentences
        profile.punctuationStyle = .standard
        profile.codeFormatting = false
        profile.customWords = ["API", "SDK", "iOS"]
        profile.textReplacements = [
            TextReplacement(pattern: "pls", replacement: "please"),
            TextReplacement(pattern: "thx", replacement: "thanks")
        ]
        profileManager.updateProfile(profile)

        // Then
        let savedProfile = profileManager.getProfile(by: profile.id)
        XCTAssertEqual(savedProfile?.name, "Work Profile")
        XCTAssertEqual(savedProfile?.customWords.count, 3)
        XCTAssertEqual(savedProfile?.textReplacements.count, 2)
    }
}
