import XCTest
@testable import SottoVoce

final class ProfileManagerTests: XCTestCase {
    var profileManager: ProfileManager!
    let testSuiteName = "TestProfileManager"

    override func setUp() {
        super.setUp()
        // Use a separate UserDefaults suite for testing
        profileManager = ProfileManager(suiteName: testSuiteName)
        // Clear any existing test data
        profileManager.deleteAllProfiles()
    }

    override func tearDown() {
        // Clean up test data
        profileManager.deleteAllProfiles()
        UserDefaults(suiteName: testSuiteName)?.removePersistentDomain(forName: testSuiteName)
        super.tearDown()
    }

    // MARK: - Save/Load Tests

    func testSaveProfilesPersistsToSharedContainer() throws {
        // Given
        let profile1 = TranscriptionProfile(name: "Profile 1")
        let profile2 = TranscriptionProfile(name: "Profile 2")

        // When
        profileManager.saveProfile(profile1)
        profileManager.saveProfile(profile2)

        // Then
        let loadedProfiles = profileManager.loadProfiles()
        XCTAssertEqual(loadedProfiles.count, 2)
        XCTAssertTrue(loadedProfiles.contains(where: { $0.name == "Profile 1" }))
        XCTAssertTrue(loadedProfiles.contains(where: { $0.name == "Profile 2" }))
    }

    func testLoadProfilesReturnsEmptyArrayWhenNoneExist() {
        // When
        let profiles = profileManager.loadProfiles()

        // Then
        XCTAssertTrue(profiles.isEmpty)
    }

    // MARK: - Active Profile Tests

    func testGetActiveProfileReturnsDefaultOnFirstRun() {
        // When
        let activeProfile = profileManager.getActiveProfile()

        // Then
        XCTAssertEqual(activeProfile.name, "Default")
        XCTAssertEqual(activeProfile.capitalizationStyle, .sentences)
    }

    func testSetActiveProfilePersistsSelection() {
        // Given
        let profile = TranscriptionProfile(name: "Custom Profile")
        profileManager.saveProfile(profile)

        // When
        profileManager.setActiveProfile(profile)

        // Then
        let activeProfile = profileManager.getActiveProfile()
        XCTAssertEqual(activeProfile.id, profile.id)
        XCTAssertEqual(activeProfile.name, "Custom Profile")
    }

    // MARK: - CRUD Tests

    func testCreateProfile() {
        // Given
        let profile = TranscriptionProfile(name: "New Profile")

        // When
        profileManager.saveProfile(profile)

        // Then
        let profiles = profileManager.loadProfiles()
        XCTAssertEqual(profiles.count, 1)
        XCTAssertEqual(profiles.first?.name, "New Profile")
    }

    func testReadProfile() {
        // Given
        let profile = TranscriptionProfile(name: "Read Test")
        profileManager.saveProfile(profile)

        // When
        let retrievedProfile = profileManager.getProfile(by: profile.id)

        // Then
        XCTAssertNotNil(retrievedProfile)
        XCTAssertEqual(retrievedProfile?.name, "Read Test")
    }

    func testUpdateProfile() {
        // Given
        var profile = TranscriptionProfile(name: "Original")
        profileManager.saveProfile(profile)

        // When
        profile.name = "Updated"
        profileManager.updateProfile(profile)

        // Then
        let updatedProfile = profileManager.getProfile(by: profile.id)
        XCTAssertEqual(updatedProfile?.name, "Updated")
    }

    func testDeleteProfile() {
        // Given
        let profile1 = TranscriptionProfile(name: "Profile 1")
        let profile2 = TranscriptionProfile(name: "Profile 2")
        profileManager.saveProfile(profile1)
        profileManager.saveProfile(profile2)

        // When
        profileManager.deleteProfile(profile1)

        // Then
        let profiles = profileManager.loadProfiles()
        XCTAssertEqual(profiles.count, 1)
        XCTAssertEqual(profiles.first?.name, "Profile 2")
    }

    func testDeleteNonexistentProfileDoesNotCrash() {
        // Given
        let profile = TranscriptionProfile(name: "Nonexistent")

        // When/Then - Should not crash
        profileManager.deleteProfile(profile)
    }

    // MARK: - Edge Cases

    func testDuplicateProfile() {
        // Given
        let original = TranscriptionProfile(
            name: "Original",
            customWords: ["Test"],
            textReplacements: [TextReplacement(pattern: "foo", replacement: "bar")]
        )
        profileManager.saveProfile(original)

        // When
        let duplicate = profileManager.duplicateProfile(original)

        // Then
        XCTAssertNotEqual(duplicate.id, original.id)
        XCTAssertEqual(duplicate.name, "Original (Copy)")
        XCTAssertEqual(duplicate.customWords, original.customWords)
        XCTAssertEqual(duplicate.textReplacements, original.textReplacements)
    }
}
