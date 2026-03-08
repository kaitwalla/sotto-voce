import XCTest
@testable import SottoVoce

final class SessionManagerTests: XCTestCase {

    override func setUp() {
        super.setUp()
        // Clear any existing session state
        SessionManager.shared.deactivateSession()
    }

    override func tearDown() {
        // Clean up after tests
        SessionManager.shared.deactivateSession()
        super.tearDown()
    }

    // MARK: - Session State Tests

    func testSessionInitiallyInactive() {
        // New session should be inactive
        XCTAssertFalse(SessionManager.shared.isSessionActive)
    }

    func testActivateSession() {
        // Activate session
        SessionManager.shared.activateSession()

        // Should now be active
        XCTAssertTrue(SessionManager.shared.isSessionActive)
    }

    func testDeactivateSession() {
        // Activate then deactivate
        SessionManager.shared.activateSession()
        XCTAssertTrue(SessionManager.shared.isSessionActive)

        SessionManager.shared.deactivateSession()
        XCTAssertFalse(SessionManager.shared.isSessionActive)
    }

    func testMultipleActivationCycles() {
        // Test multiple activation/deactivation cycles
        for _ in 0..<3 {
            SessionManager.shared.activateSession()
            XCTAssertTrue(SessionManager.shared.isSessionActive)

            SessionManager.shared.deactivateSession()
            XCTAssertFalse(SessionManager.shared.isSessionActive)
        }
    }

    func testRefreshSession() {
        // Activate session
        SessionManager.shared.activateSession()
        let firstCheck = SessionManager.shared.isSessionActive
        XCTAssertTrue(firstCheck)

        // Get timestamp before refresh
        let defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
        let timestampBefore = defaults?.double(forKey: "sessionTimestamp") ?? 0

        // Refresh immediately (timestamp should update)
        SessionManager.shared.refreshSession()

        // Get timestamp after refresh
        let timestampAfter = defaults?.double(forKey: "sessionTimestamp") ?? 0

        // Should still be active and timestamp should be updated
        XCTAssertTrue(SessionManager.shared.isSessionActive)
        XCTAssertGreaterThanOrEqual(timestampAfter, timestampBefore)
    }

    func testSessionPersistsAcrossInstances() {
        // Activate session
        SessionManager.shared.activateSession()
        XCTAssertTrue(SessionManager.shared.isSessionActive)

        // Verify data was written to UserDefaults (which persists across process restarts)
        let defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
        let isActive = defaults?.bool(forKey: "activeTranscriptionSession") ?? false
        XCTAssertTrue(isActive, "Session state should be persisted in UserDefaults")

        // Verify timestamp was also written
        let timestamp = defaults?.double(forKey: "sessionTimestamp") ?? 0
        XCTAssertGreaterThan(timestamp, 0, "Session timestamp should be persisted in UserDefaults")
    }

    // Note: Session expiration test would require mocking the timeout
    // or waiting 1 hour, which is impractical for unit tests
    // In production, we rely on the timestamp check logic
}
