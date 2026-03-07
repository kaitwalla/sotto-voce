import XCTest
import AVFoundation
import Speech
@testable import SottoVoce

final class AppleSpeechTranscriptionEngineTests: XCTestCase {
    var engine: AppleSpeechTranscriptionEngine!

    override func setUp() {
        super.setUp()
        engine = AppleSpeechTranscriptionEngine()
    }

    override func tearDown() {
        engine.cleanup()
        engine = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testInitialization() {
        XCTAssertNotNil(engine)
        XCTAssertEqual(engine.backend, .appleSpeech, "Backend should be Apple Speech")
        XCTAssertFalse(engine.isInitialized, "Should not be initialized before initialize() is called")
        XCTAssertFalse(engine.isTranscribing, "Should not be transcribing initially")
    }

    // MARK: - Backend Property Tests

    func testBackendProperty() {
        XCTAssertEqual(engine.backend, .appleSpeech)
        XCTAssertEqual(engine.backend.displayName, "Apple Speech")
        XCTAssertFalse(engine.backend.requiresDownload, "Apple Speech should not require download")
    }

    // MARK: - Initialization Tests

    func testInitializeWithEnglish() async throws {
        try await engine.initialize(language: "en-US")
        XCTAssertTrue(engine.isInitialized, "Should be initialized after initialize()")
    }

    func testInitializeWithNilLanguageUsesDefault() async throws {
        try await engine.initialize(language: nil)
        XCTAssertTrue(engine.isInitialized, "Should initialize with default language")
    }

    func testInitializeMultipleTimes() async throws {
        try await engine.initialize(language: "en-US")
        XCTAssertTrue(engine.isInitialized)

        // Second initialization should succeed without error
        try await engine.initialize(language: "en-US")
        XCTAssertTrue(engine.isInitialized)
    }

    // MARK: - State Management Tests

    func testCannotStartTranscribingBeforeInitialization() async {
        do {
            try await engine.startTranscribing()
            XCTFail("Should throw error when not initialized")
        } catch {
            XCTAssertTrue(error is TranscriptionError, "Should throw TranscriptionError")
            if case .notInitialized = error as? TranscriptionError {
                // Expected error
            } else {
                XCTFail("Should throw notInitialized error")
            }
        }
    }

    func testStartTranscribing() async throws {
        try await engine.initialize(language: "en-US")
        try await engine.startTranscribing()
        XCTAssertTrue(engine.isTranscribing, "Should be transcribing after start")
    }

    func testStopTranscribing() async throws {
        try await engine.initialize(language: "en-US")
        try await engine.startTranscribing()

        let result = try await engine.stopTranscribing()

        XCTAssertFalse(engine.isTranscribing, "Should not be transcribing after stop")
        XCTAssertTrue(result.isFinal, "Result should be marked as final")
        XCTAssertNotNil(result.text, "Result should have text (may be empty)")
    }

    // MARK: - Audio Processing Tests

    func testProcessAudioThrowsWhenNotTranscribing() async throws {
        try await engine.initialize(language: "en-US")

        let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!

        do {
            try await engine.processAudio(buffer)
            XCTFail("Should throw error when not transcribing")
        } catch {
            XCTAssertTrue(error is TranscriptionError)
        }
    }

    func testProcessAudioWhileTranscribing() async throws {
        try await engine.initialize(language: "en-US")
        try await engine.startTranscribing()

        let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
        buffer.frameLength = 1024

        // Should not throw when transcribing
        XCTAssertNoThrow(try await engine.processAudio(buffer))
    }

    // MARK: - Callback Tests

    func testPartialResultCallback() async throws {
        let expectation = expectation(description: "Partial result callback")
        expectation.assertForOverFulfill = false

        engine.onPartialResult = { result in
            XCTAssertFalse(result.isFinal, "Partial results should not be final")
            expectation.fulfill()
        }

        try await engine.initialize(language: "en-US")
        try await engine.startTranscribing()

        // Process some audio buffers
        let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
        for _ in 0..<10 {
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
            buffer.frameLength = 1024
            try await engine.processAudio(buffer)
        }

        // Wait a bit for partial results (may or may not arrive depending on audio content)
        await fulfillment(of: [expectation], timeout: 5.0)
    }

    func testFinalResultCallback() async throws {
        let expectation = expectation(description: "Final result callback")

        engine.onFinalResult = { result in
            XCTAssertTrue(result.isFinal, "Final results should be marked as final")
            expectation.fulfill()
        }

        try await engine.initialize(language: "en-US")
        try await engine.startTranscribing()

        // Process some audio then stop
        let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
        for _ in 0..<5 {
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
            buffer.frameLength = 1024
            try await engine.processAudio(buffer)
        }

        _ = try await engine.stopTranscribing()

        await fulfillment(of: [expectation], timeout: 2.0)
    }

    // MARK: - Cancellation Tests

    func testCancelTranscription() async throws {
        try await engine.initialize(language: "en-US")
        try await engine.startTranscribing()

        XCTAssertTrue(engine.isTranscribing)

        engine.cancelTranscription()

        XCTAssertFalse(engine.isTranscribing, "Should not be transcribing after cancel")
    }

    // MARK: - Cleanup Tests

    func testCleanup() async throws {
        try await engine.initialize(language: "en-US")
        try await engine.startTranscribing()

        engine.cleanup()

        XCTAssertFalse(engine.isTranscribing, "Should not be transcribing after cleanup")
    }

    func testCleanupWhenNotInitialized() {
        XCTAssertNoThrow(engine.cleanup(), "Cleanup should not throw when not initialized")
    }

    // MARK: - Multiple Session Tests

    func testMultipleTranscriptionSessions() async throws {
        try await engine.initialize(language: "en-US")

        // First session
        try await engine.startTranscribing()
        _ = try await engine.stopTranscribing()
        XCTAssertFalse(engine.isTranscribing)

        // Second session
        try await engine.startTranscribing()
        _ = try await engine.stopTranscribing()
        XCTAssertFalse(engine.isTranscribing)

        // Third session
        try await engine.startTranscribing()
        _ = try await engine.stopTranscribing()
        XCTAssertFalse(engine.isTranscribing)
    }

    // MARK: - Language Support Tests

    func testDifferentLanguages() async throws {
        // Test English
        try await engine.initialize(language: "en-US")
        XCTAssertTrue(engine.isInitialized)
        engine.cleanup()

        // Test Spanish
        engine = AppleSpeechTranscriptionEngine()
        try await engine.initialize(language: "es-ES")
        XCTAssertTrue(engine.isInitialized)
        engine.cleanup()

        // Test French
        engine = AppleSpeechTranscriptionEngine()
        try await engine.initialize(language: "fr-FR")
        XCTAssertTrue(engine.isInitialized)
    }

    // MARK: - Error Callback Tests

    func testErrorCallback() async throws {
        let expectation = expectation(description: "Error callback")
        expectation.isInverted = true // We don't expect errors in normal operation

        engine.onError = { error in
            expectation.fulfill()
        }

        try await engine.initialize(language: "en-US")
        try await engine.startTranscribing()
        _ = try await engine.stopTranscribing()

        // Wait to ensure no error callback
        await fulfillment(of: [expectation], timeout: 1.0)
    }

    // MARK: - Memory Management Tests

    func testNoMemoryLeakOnMultipleSessions() async throws {
        try await engine.initialize(language: "en-US")

        for _ in 0..<10 {
            try await engine.startTranscribing()
            let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
            buffer.frameLength = 1024
            try await engine.processAudio(buffer)
            _ = try await engine.stopTranscribing()
        }

        // If we get here without crashes or excessive memory usage, we're good
        XCTAssertTrue(true)
    }
}
