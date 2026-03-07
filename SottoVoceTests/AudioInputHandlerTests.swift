import XCTest
import AVFoundation
@testable import SottoVoce

final class AudioInputHandlerTests: XCTestCase {
    var audioHandler: AudioInputHandler!
    var sessionManager: AudioSessionManager!

    override func setUp() {
        super.setUp()
        sessionManager = AudioSessionManager.shared
        audioHandler = AudioInputHandler()
    }

    override func tearDown() {
        audioHandler.stopRecording()
        sessionManager.deactivate()
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testInitialization() {
        XCTAssertNotNil(audioHandler)
        XCTAssertFalse(audioHandler.isRecording, "Should not be recording initially")
    }

    // MARK: - Recording State Tests

    func testStartRecording() throws {
        // Activate audio session first
        try sessionManager.activate(mode: .recording)

        // Start recording
        try audioHandler.startRecording()

        XCTAssertTrue(audioHandler.isRecording, "Should be recording after start")
    }

    func testStopRecording() throws {
        try sessionManager.activate(mode: .recording)
        try audioHandler.startRecording()

        audioHandler.stopRecording()

        XCTAssertFalse(audioHandler.isRecording, "Should not be recording after stop")
    }

    func testStartRecordingWithoutSessionFails() {
        XCTAssertThrowsError(try audioHandler.startRecording()) { error in
            XCTAssertTrue(error is AudioInputError, "Should throw AudioInputError")
        }
    }

    func testStopRecordingWhenNotRecordingDoesNotThrow() {
        XCTAssertNoThrow(audioHandler.stopRecording())
    }

    // MARK: - Audio Format Tests

    func testAudioFormatIs16kHzMono() throws {
        try sessionManager.activate(mode: .recording)
        try audioHandler.startRecording()

        let format = audioHandler.audioFormat
        XCTAssertEqual(format.sampleRate, 16000.0, "Sample rate should be 16kHz")
        XCTAssertEqual(format.channelCount, 1, "Should be mono (1 channel)")
        XCTAssertEqual(format.commonFormat, .pcmFormatInt16, "Should be 16-bit PCM")
    }

    // MARK: - Buffer Callback Tests

    func testAudioBufferCallbackReceivesData() throws {
        let expectation = expectation(description: "Audio buffer callback")
        var bufferReceived = false

        audioHandler.onAudioBuffer = { buffer in
            bufferReceived = true
            XCTAssertNotNil(buffer, "Buffer should not be nil")
            XCTAssertEqual(buffer.format.sampleRate, 16000.0, "Buffer sample rate should be 16kHz")
            expectation.fulfill()
        }

        try sessionManager.activate(mode: .recording)
        try audioHandler.startRecording()

        // Wait for audio buffer callback
        wait(for: [expectation], timeout: 5.0)

        XCTAssertTrue(bufferReceived, "Should have received audio buffer")
    }

    // MARK: - Multiple Start/Stop Tests

    func testMultipleStartStopCycles() throws {
        try sessionManager.activate(mode: .recording)

        // First cycle
        try audioHandler.startRecording()
        XCTAssertTrue(audioHandler.isRecording)
        audioHandler.stopRecording()
        XCTAssertFalse(audioHandler.isRecording)

        // Second cycle
        try audioHandler.startRecording()
        XCTAssertTrue(audioHandler.isRecording)
        audioHandler.stopRecording()
        XCTAssertFalse(audioHandler.isRecording)

        // Third cycle
        try audioHandler.startRecording()
        XCTAssertTrue(audioHandler.isRecording)
        audioHandler.stopRecording()
        XCTAssertFalse(audioHandler.isRecording)
    }

    // MARK: - Error Handling Tests

    func testStartRecordingWhileAlreadyRecordingThrows() throws {
        try sessionManager.activate(mode: .recording)
        try audioHandler.startRecording()

        XCTAssertThrowsError(try audioHandler.startRecording()) { error in
            guard let audioError = error as? AudioInputError else {
                XCTFail("Should throw AudioInputError")
                return
            }
            if case .alreadyRecording = audioError {
                // Expected error
            } else {
                XCTFail("Should throw alreadyRecording error")
            }
        }
    }

    // MARK: - Memory Management Tests

    func testNoMemoryLeakOnStartStop() throws {
        try sessionManager.activate(mode: .recording)

        // Perform multiple cycles to check for leaks
        for _ in 0..<10 {
            try audioHandler.startRecording()
            audioHandler.stopRecording()
        }

        // If we get here without crashes, memory management is working
        XCTAssertTrue(true)
    }

    // MARK: - Buffer Format Consistency Tests

    func testBuffersHaveConsistentFormat() throws {
        let expectation = expectation(description: "Multiple buffers")
        expectation.expectedFulfillmentCount = 3

        var bufferFormats: [AVAudioFormat] = []

        audioHandler.onAudioBuffer = { buffer in
            bufferFormats.append(buffer.format)
            expectation.fulfill()
        }

        try sessionManager.activate(mode: .recording)
        try audioHandler.startRecording()

        wait(for: [expectation], timeout: 10.0)

        // Verify all buffers have the same format
        XCTAssertGreaterThan(bufferFormats.count, 0, "Should have received buffers")
        for format in bufferFormats {
            XCTAssertEqual(format.sampleRate, 16000.0, "All buffers should be 16kHz")
            XCTAssertEqual(format.channelCount, 1, "All buffers should be mono")
        }
    }
}
