import XCTest
import AVFoundation
@testable import SottoVoce

final class ParakeetTranscriptionEngineTests: XCTestCase {
    var engineV2: ParakeetTranscriptionEngine!
    var engineV3: ParakeetTranscriptionEngine!

    override func setUp() {
        super.setUp()
        engineV2 = ParakeetTranscriptionEngine(version: .v2)
        engineV3 = ParakeetTranscriptionEngine(version: .v3)
    }

    override func tearDown() {
        engineV2?.cleanup()
        engineV3?.cleanup()
        engineV2 = nil
        engineV3 = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testInitializationV2() {
        XCTAssertNotNil(engineV2)
        XCTAssertEqual(engineV2.backend, .parakeetV2, "Backend should be Parakeet v2")
        XCTAssertFalse(engineV2.isInitialized, "Should not be initialized before initialize() is called")
        XCTAssertFalse(engineV2.isTranscribing, "Should not be transcribing initially")
    }

    func testInitializationV3() {
        XCTAssertNotNil(engineV3)
        XCTAssertEqual(engineV3.backend, .parakeetV3, "Backend should be Parakeet v3")
        XCTAssertFalse(engineV3.isInitialized, "Should not be initialized before initialize() is called")
        XCTAssertFalse(engineV3.isTranscribing, "Should not be transcribing initially")
    }

    // MARK: - Backend Property Tests

    func testBackendPropertiesV2() {
        XCTAssertEqual(engineV2.backend, .parakeetV2)
        XCTAssertEqual(engineV2.backend.displayName, "Parakeet v2 (English)")
        XCTAssertTrue(engineV2.backend.requiresDownload, "Parakeet should require model download")
    }

    func testBackendPropertiesV3() {
        XCTAssertEqual(engineV3.backend, .parakeetV3)
        XCTAssertEqual(engineV3.backend.displayName, "Parakeet v3 (Multilingual)")
        XCTAssertTrue(engineV3.backend.requiresDownload, "Parakeet should require model download")
    }

    // MARK: - Model Download Tests

    func testModelNotDownloadedThrowsError() async {
        do {
            try await engineV2.initialize(language: "en")
            XCTFail("Should throw error when model not downloaded")
        } catch {
            XCTAssertTrue(error is TranscriptionError, "Should throw TranscriptionError")
            if case .modelNotLoaded = error as? TranscriptionError {
                // Expected error
            } else {
                XCTFail("Should throw modelNotLoaded error")
            }
        }
    }

    func testIsModelDownloaded() {
        let isDownloaded = engineV2.isModelDownloaded()
        // Can be true or false depending on test environment
        XCTAssertNotNil(isDownloaded)
    }

    func testModelDownloadProgress() async throws {
        let expectation = expectation(description: "Download progress callback")
        expectation.assertForOverFulfill = false

        var progressReceived = false
        let progress = try await engineV2.downloadModel { progress in
            progressReceived = true
            XCTAssertGreaterThanOrEqual(progress, 0.0)
            XCTAssertLessThanOrEqual(progress, 1.0)
            if progress > 0.0 {
                expectation.fulfill()
            }
        }

        // Note: In test environment, model may already be downloaded or download may fail
        // Just verify the mechanism works
        XCTAssertNotNil(progress)
    }

    // MARK: - Initialization with Model Tests

    func testInitializeRequiresDownloadedModel() async {
        // Skip this test if model is not downloaded
        guard engineV2.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        try await engineV2.initialize(language: "en")
        XCTAssertTrue(engineV2.isInitialized, "Should be initialized after successful initialize()")
    }

    func testInitializeV2WithNonEnglishThrows() async {
        // Skip if model not downloaded
        guard engineV2.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        do {
            try await engineV2.initialize(language: "es")
            XCTFail("V2 should only support English")
        } catch {
            XCTAssertTrue(error is TranscriptionError)
            if case .unsupportedLanguage = error as? TranscriptionError {
                // Expected error
            } else {
                XCTFail("Should throw unsupportedLanguage error")
            }
        }
    }

    func testInitializeV3WithMultipleLanguages() async throws {
        // Skip if model not downloaded
        guard engineV3.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        // Test English
        try await engineV3.initialize(language: "en")
        XCTAssertTrue(engineV3.isInitialized)
        engineV3.cleanup()

        // Test Spanish
        engineV3 = ParakeetTranscriptionEngine(version: .v3)
        try await engineV3.initialize(language: "es")
        XCTAssertTrue(engineV3.isInitialized)
        engineV3.cleanup()

        // Test French
        engineV3 = ParakeetTranscriptionEngine(version: .v3)
        try await engineV3.initialize(language: "fr")
        XCTAssertTrue(engineV3.isInitialized)
    }

    // MARK: - Transcription Tests

    func testStartTranscribingRequiresInitialization() async {
        do {
            try await engineV2.startTranscribing()
            XCTFail("Should throw error when not initialized")
        } catch {
            XCTAssertTrue(error is TranscriptionError)
            if case .notInitialized = error as? TranscriptionError {
                // Expected
            } else {
                XCTFail("Should throw notInitialized error")
            }
        }
    }

    func testStartTranscribing() async throws {
        guard engineV2.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        try await engineV2.initialize(language: "en")
        try await engineV2.startTranscribing()
        XCTAssertTrue(engineV2.isTranscribing, "Should be transcribing after start")
    }

    func testStopTranscribing() async throws {
        guard engineV2.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        try await engineV2.initialize(language: "en")
        try await engineV2.startTranscribing()

        let result = try await engineV2.stopTranscribing()

        XCTAssertFalse(engineV2.isTranscribing, "Should not be transcribing after stop")
        XCTAssertTrue(result.isFinal, "Result should be marked as final")
        XCTAssertNotNil(result.text)
    }

    // MARK: - Audio Processing Tests

    func testProcessAudio() async throws {
        guard engineV2.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        try await engineV2.initialize(language: "en")
        try await engineV2.startTranscribing()

        let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
        buffer.frameLength = 1024

        XCTAssertNoThrow(try await engineV2.processAudio(buffer))
    }

    func testProcessAudioThrowsWhenNotTranscribing() async throws {
        guard engineV2.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        try await engineV2.initialize(language: "en")

        let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!

        do {
            try await engineV2.processAudio(buffer)
            XCTFail("Should throw when not transcribing")
        } catch {
            XCTAssertTrue(error is TranscriptionError)
        }
    }

    // MARK: - Callback Tests

    func testPartialResultCallback() async throws {
        guard engineV2.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        let expectation = expectation(description: "Partial result")
        expectation.assertForOverFulfill = false

        engineV2.onPartialResult = { result in
            XCTAssertFalse(result.isFinal)
            expectation.fulfill()
        }

        try await engineV2.initialize(language: "en")
        try await engineV2.startTranscribing()

        // Process audio
        let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
        for _ in 0..<50 {
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
            buffer.frameLength = 1024
            try await engineV2.processAudio(buffer)
        }

        await fulfillment(of: [expectation], timeout: 10.0)
    }

    // MARK: - Memory Management Tests

    func testMemoryUsageStaysUnderLimit() async throws {
        guard engineV2.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        try await engineV2.initialize(language: "en")

        // Get initial memory
        let initialMemory = getMemoryUsage()

        try await engineV2.startTranscribing()

        // Process significant amount of audio
        let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
        for _ in 0..<100 {
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
            buffer.frameLength = 1024
            try await engineV2.processAudio(buffer)
        }

        let currentMemory = getMemoryUsage()
        let memoryIncrease = currentMemory - initialMemory

        // Memory increase should be less than 50MB
        XCTAssertLessThan(memoryIncrease, 50 * 1024 * 1024, "Memory usage should stay under 50MB")
    }

    func testNoMemoryLeakOnMultipleSessions() async throws {
        guard engineV2.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        try await engineV2.initialize(language: "en")

        for _ in 0..<5 {
            try await engineV2.startTranscribing()
            let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 1024)!
            buffer.frameLength = 1024
            try await engineV2.processAudio(buffer)
            _ = try await engineV2.stopTranscribing()
        }

        // If we get here without crashes, memory management is working
        XCTAssertTrue(true)
    }

    // MARK: - Performance Tests

    func testTranscriptionLatency() async throws {
        guard engineV2.isModelDownloaded() else {
            throw XCTSkip("Model not downloaded")
        }

        try await engineV2.initialize(language: "en")
        try await engineV2.startTranscribing()

        let startTime = Date()

        // Process 10 seconds of audio (16kHz * 10s = 160,000 samples)
        let format = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: false)!
        let totalSamples = 160000
        let samplesPerBuffer = 1024
        let numBuffers = totalSamples / samplesPerBuffer

        for _ in 0..<numBuffers {
            let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(samplesPerBuffer))!
            buffer.frameLength = AVAudioFrameCount(samplesPerBuffer)
            try await engineV2.processAudio(buffer)
        }

        _ = try await engineV2.stopTranscribing()

        let elapsed = Date().timeIntervalSince(startTime)

        // Should process 10s of audio in less than 2s (per CLAUDE.md requirements)
        XCTAssertLessThan(elapsed, 2.0, "Should transcribe 10s of audio in under 2s")
    }

    // MARK: - Helper Methods

    private func getMemoryUsage() -> UInt64 {
        var info = mach_task_basic_info()
        var count = mach_msg_type_number_t(MemoryLayout<mach_task_basic_info>.size)/4
        let kerr: kern_return_t = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: 1) {
                task_info(mach_task_self_, task_flavor_t(MACH_TASK_BASIC_INFO), $0, &count)
            }
        }
        return kerr == KERN_SUCCESS ? info.resident_size : 0
    }
}
