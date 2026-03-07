import Foundation
import AVFoundation

/// Result from a transcription operation
public struct TranscriptionResult {
    /// The transcribed text
    public let text: String

    /// Whether this is a partial result (streaming) or final
    public let isFinal: Bool

    /// Confidence score (0.0-1.0) if available
    public let confidence: Double?

    /// Language detected or specified
    public let language: String?

    public init(text: String, isFinal: Bool, confidence: Double? = nil, language: String? = nil) {
        self.text = text
        self.isFinal = isFinal
        self.confidence = confidence
        self.language = language
    }
}

/// Errors that can occur during transcription
public enum TranscriptionError: Error, LocalizedError {
    case notInitialized
    case modelNotLoaded
    case modelDownloadFailed(String)
    case audioProcessingFailed(String)
    case insufficientMemory
    case permissionDenied
    case unsupportedLanguage(String)
    case unknown(String)

    public var errorDescription: String? {
        switch self {
        case .notInitialized:
            return "Transcription engine not initialized"
        case .modelNotLoaded:
            return "Transcription model not loaded"
        case .modelDownloadFailed(let reason):
            return "Model download failed: \(reason)"
        case .audioProcessingFailed(let reason):
            return "Audio processing failed: \(reason)"
        case .insufficientMemory:
            return "Insufficient memory for transcription"
        case .permissionDenied:
            return "Microphone permission denied"
        case .unsupportedLanguage(let lang):
            return "Unsupported language: \(lang)"
        case .unknown(let reason):
            return "Unknown error: \(reason)"
        }
    }
}

/// Supported transcription backend types
public enum TranscriptionBackend: String, Codable {
    case parakeetV2 = "parakeet_v2"
    case parakeetV3 = "parakeet_v3"
    case appleSpeech = "apple_speech"

    public var displayName: String {
        switch self {
        case .parakeetV2:
            return "Parakeet v2 (English)"
        case .parakeetV3:
            return "Parakeet v3 (Multilingual)"
        case .appleSpeech:
            return "Apple Speech"
        }
    }

    public var requiresDownload: Bool {
        switch self {
        case .parakeetV2, .parakeetV3:
            return true
        case .appleSpeech:
            return false
        }
    }
}

/// Protocol for transcription engine implementations
public protocol TranscriptionEngine: AnyObject {
    /// The backend type this engine implements
    var backend: TranscriptionBackend { get }

    /// Whether the engine is currently initialized and ready
    var isInitialized: Bool { get }

    /// Whether the engine is currently transcribing
    var isTranscribing: Bool { get }

    /// Callback for partial transcription results (streaming)
    var onPartialResult: ((TranscriptionResult) -> Void)? { get set }

    /// Callback for final transcription results
    var onFinalResult: ((TranscriptionResult) -> Void)? { get set }

    /// Callback for errors during transcription
    var onError: ((TranscriptionError) -> Void)? { get set }

    /// Initialize the engine and load models
    /// - Parameter language: Optional language code (e.g., "en", "es"). Nil for auto-detect.
    /// - Throws: TranscriptionError if initialization fails
    func initialize(language: String?) async throws

    /// Start transcribing from audio samples
    /// - Parameter audioBuffer: Audio buffer in 16kHz mono format
    /// - Throws: TranscriptionError if transcription fails
    func startTranscribing() async throws

    /// Process audio samples during transcription
    /// - Parameter audioBuffer: Audio buffer in 16kHz mono format
    /// - Throws: TranscriptionError if processing fails
    func processAudio(_ audioBuffer: AVAudioPCMBuffer) async throws

    /// Stop transcribing and finalize the result
    /// - Returns: Final transcription result
    /// - Throws: TranscriptionError if finalization fails
    @discardableResult
    func stopTranscribing() async throws -> TranscriptionResult

    /// Cancel ongoing transcription without finalizing
    func cancelTranscription()

    /// Clean up resources
    func cleanup()
}

/// Extension with default implementations
public extension TranscriptionEngine {
    func cancelTranscription() {
        // Default implementation - subclasses can override
    }

    func cleanup() {
        // Default implementation - subclasses can override
    }
}
