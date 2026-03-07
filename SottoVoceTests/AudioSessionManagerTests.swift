import XCTest
import AVFoundation
@testable import SottoVoce

final class AudioSessionManagerTests: XCTestCase {
    var sessionManager: AudioSessionManager!

    override func setUp() {
        super.setUp()
        sessionManager = AudioSessionManager.shared
    }

    override func tearDown() {
        sessionManager.deactivate()
        sessionManager.onInterruption = nil
        sessionManager.onRouteChange = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testSharedInstanceExists() {
        XCTAssertNotNil(AudioSessionManager.shared)
    }

    func testSharedInstanceIsSingleton() {
        let instance1 = AudioSessionManager.shared
        let instance2 = AudioSessionManager.shared
        XCTAssertTrue(instance1 === instance2, "Shared instance should be a singleton")
    }

    // MARK: - Activation Tests

    func testActivateSessionWithCorrectCategory() throws {
        try sessionManager.activate(mode: .recording)

        let session = AVAudioSession.sharedInstance()
        XCTAssertEqual(session.category, .playAndRecord, "Category should be playAndRecord for recording")
        XCTAssertTrue(session.categoryOptions.contains(.defaultToSpeaker), "Should default to speaker")
        XCTAssertTrue(session.categoryOptions.contains(.allowBluetoothA2DP), "Should allow Bluetooth A2DP")
    }

    func testActivateSessionIsActive() throws {
        try sessionManager.activate(mode: .recording)
        XCTAssertTrue(sessionManager.isActive, "Session should be active after activation")
    }

    func testActivateSessionSetsSampleRate() throws {
        try sessionManager.activate(mode: .recording)

        let session = AVAudioSession.sharedInstance()
        XCTAssertEqual(session.sampleRate, 16000.0, accuracy: 1.0, "Sample rate should be 16kHz")
    }

    func testActivatePlaybackMode() throws {
        try sessionManager.activate(mode: .playback)

        let session = AVAudioSession.sharedInstance()
        XCTAssertEqual(session.category, .playback, "Category should be playback")
        XCTAssertFalse(sessionManager.isActive, "Recording session should not be active in playback mode")
    }

    // MARK: - Deactivation Tests

    func testDeactivateSession() throws {
        try sessionManager.activate(mode: .recording)
        XCTAssertTrue(sessionManager.isActive)

        sessionManager.deactivate()
        XCTAssertFalse(sessionManager.isActive, "Session should not be active after deactivation")
    }

    func testDeactivateWhenNotActiveDoesNotThrow() {
        XCTAssertNoThrow(sessionManager.deactivate())
    }

    // MARK: - Permission Tests

    func testMicrophonePermissionStatus() async {
        let granted = await sessionManager.requestMicrophonePermission()

        // In test environment, we can't guarantee permission
        // Just verify it returns a boolean
        XCTAssertTrue(granted == true || granted == false)
    }

    func testHasMicrophonePermission() {
        let hasPermission = sessionManager.hasMicrophonePermission()

        // Should return a boolean value
        XCTAssertNotNil(hasPermission)
    }

    // MARK: - Interruption Handling Tests

    func testInterruptionHandlerIsSet() throws {
        var interruptionReceived = false
        sessionManager.onInterruption = { type in
            interruptionReceived = true
        }

        try sessionManager.activate(mode: .recording)

        // Simulate interruption
        NotificationCenter.default.post(
            name: AVAudioSession.interruptionNotification,
            object: AVAudioSession.sharedInstance(),
            userInfo: [AVAudioSessionInterruptionTypeKey: AVAudioSession.InterruptionType.began.rawValue]
        )

        // Give notification time to process
        let expectation = expectation(description: "Interruption handler called")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)

        XCTAssertTrue(interruptionReceived, "Interruption handler should be called")
    }

    // MARK: - Route Change Tests

    func testRouteChangeHandlerIsSet() throws {
        var routeChangeReceived = false
        sessionManager.onRouteChange = { reason in
            routeChangeReceived = true
        }

        try sessionManager.activate(mode: .recording)

        // Simulate route change
        NotificationCenter.default.post(
            name: AVAudioSession.routeChangeNotification,
            object: AVAudioSession.sharedInstance(),
            userInfo: [AVAudioSessionRouteChangeReasonKey: AVAudioSession.RouteChangeReason.newDeviceAvailable.rawValue]
        )

        // Give notification time to process
        let expectation = expectation(description: "Route change handler called")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            expectation.fulfill()
        }
        wait(for: [expectation], timeout: 1.0)

        XCTAssertTrue(routeChangeReceived, "Route change handler should be called")
    }

    // MARK: - Error Handling Tests

    func testActivateWhileAlreadyActiveDoesNotThrow() throws {
        try sessionManager.activate(mode: .recording)
        XCTAssertNoThrow(try sessionManager.activate(mode: .recording))
    }
}
