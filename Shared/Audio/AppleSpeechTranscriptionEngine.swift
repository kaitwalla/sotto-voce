import Foundation
import AVFoundation
import Speech

/// Transcription engine using Apple's Speech framework
public class AppleSpeechTranscriptionEngine: TranscriptionEngine {
    // MARK: - TranscriptionEngine Protocol Properties

    public let backend: TranscriptionBackend = .appleSpeech

    public private(set) var isInitialized: Bool = false
    public private(set) var isTranscribing: Bool = false

    public var onPartialResult: ((TranscriptionResult) -> Void)?
    public var onFinalResult: ((TranscriptionResult) -> Void)?
    public var onError: ((TranscriptionError) -> Void)?

    // MARK: - Private Properties

    private var recognizer: SFSpeechRecognizer?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private var currentLanguage: String?
    private var lastTranscription: String = ""

    // MARK: - Initialization

    public init() {
        // Initialization
    }

    deinit {
        cleanup()
    }

    // MARK: - TranscriptionEngine Protocol Methods

    public func initialize(language: String?) async throws {
        // Use provided language or default to device language
        let locale: Locale
        if let language = language {
            locale = Locale(identifier: language)
        } else {
            locale = Locale.current
        }

        // Create speech recognizer for the locale
        guard let recognizer = SFSpeechRecognizer(locale: locale) else {
            throw TranscriptionError.unsupportedLanguage(locale.identifier)
        }

        // Check if recognition is available
        guard recognizer.isAvailable else {
            throw TranscriptionError.modelNotLoaded
        }

        // Request authorization if needed
        let authStatus = SFSpeechRecognizer.authorizationStatus()
        if authStatus != .authorized {
            let status = await requestAuthorization()
            guard status == .authorized else {
                throw TranscriptionError.permissionDenied
            }
        }

        self.recognizer = recognizer
        self.currentLanguage = locale.identifier
        self.isInitialized = true
    }

    public func startTranscribing() async throws {
        guard isInitialized else {
            throw TranscriptionError.notInitialized
        }

        guard !isTranscribing else {
            // Already transcribing, just return
            return
        }

        // Reset last transcription
        lastTranscription = ""

        // Create recognition request
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.requiresOnDeviceRecognition = false // Use cloud for better accuracy

        recognitionRequest = request

        // Start recognition task
        guard let recognizer = recognizer else {
            throw TranscriptionError.notInitialized
        }

        // Set isTranscribing BEFORE starting the task to avoid race condition
        isTranscribing = true

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self = self else { return }

            if let error = error {
                let transcriptionError = TranscriptionError.audioProcessingFailed(error.localizedDescription)
                self.onError?(transcriptionError)
                return
            }

            if let result = result {
                let transcribedText = result.bestTranscription.formattedString
                self.lastTranscription = transcribedText // Store for later retrieval

                let transcriptionResult = TranscriptionResult(
                    text: transcribedText,
                    isFinal: result.isFinal,
                    confidence: self.averageConfidence(from: result.bestTranscription),
                    language: self.currentLanguage
                )

                if result.isFinal {
                    self.onFinalResult?(transcriptionResult)
                } else {
                    self.onPartialResult?(transcriptionResult)
                }
            }
        }
    }

    public func processAudio(_ audioBuffer: AVAudioPCMBuffer) async throws {
        guard isTranscribing else {
            throw TranscriptionError.audioProcessingFailed("Not currently transcribing")
        }

        guard let request = recognitionRequest else {
            throw TranscriptionError.audioProcessingFailed("No active recognition request")
        }

        // Append audio buffer to the recognition request
        request.append(audioBuffer)
    }

    public func stopTranscribing() async throws -> TranscriptionResult {
        guard isTranscribing else {
            // Return empty result if not transcribing
            return TranscriptionResult(text: "", isFinal: true, confidence: nil, language: currentLanguage)
        }

        // Finish the recognition request
        recognitionRequest?.endAudio()

        // Wait a bit for final results
        try? await Task.sleep(nanoseconds: 100_000_000) // 100ms

        // Get the final text from the last received transcription
        let finalText = lastTranscription

        // Clean up
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
        isTranscribing = false

        let result = TranscriptionResult(
            text: finalText,
            isFinal: true,
            confidence: nil,
            language: currentLanguage
        )

        onFinalResult?(result)

        return result
    }

    public func cancelTranscription() {
        recognitionTask?.cancel()
        recognitionTask = nil
        recognitionRequest = nil
        isTranscribing = false
    }

    public func cleanup() {
        cancelTranscription()
        recognizer = nil
        isInitialized = false
    }

    // MARK: - Private Methods

    private func requestAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }

    private func averageConfidence(from transcription: SFTranscription) -> Double? {
        guard !transcription.segments.isEmpty else { return nil }

        let totalConfidence = transcription.segments.reduce(0.0) { sum, segment in
            sum + Double(segment.confidence)
        }

        return totalConfidence / Double(transcription.segments.count)
    }
}
