import Foundation
import AVFoundation
import FluidAudio

/// Transcription engine using Parakeet models via FluidAudio
public class ParakeetTranscriptionEngine: TranscriptionEngine {
    // MARK: - Public Types

    public enum ParakeetVersion {
        case v2  // English only
        case v3  // Multilingual (25 languages)

        var backend: TranscriptionBackend {
            switch self {
            case .v2: return .parakeetV2
            case .v3: return .parakeetV3
            }
        }

        var supportedLanguages: Set<String> {
            switch self {
            case .v2:
                return ["en", "en-US", "en-GB"]
            case .v3:
                return ["bg", "ca", "cs", "da", "de", "el", "en", "es", "et", "fi", "fr",
                        "hr", "hu", "it", "lt", "lv", "mt", "nl", "pl", "pt", "ro", "sk",
                        "sl", "sv", "en-US", "en-GB", "de-DE", "fr-FR", "es-ES", "it-IT"]
            }
        }
    }

    // MARK: - TranscriptionEngine Protocol Properties

    public let backend: TranscriptionBackend
    public private(set) var isInitialized: Bool = false
    public private(set) var isTranscribing: Bool = false

    public var onPartialResult: ((TranscriptionResult) -> Void)?
    public var onFinalResult: ((TranscriptionResult) -> Void)?
    public var onError: ((TranscriptionError) -> Void)?

    // MARK: - Private Properties

    private let version: ParakeetVersion
    private var currentLanguage: String?

    // FluidAudio components
    private var asrManager: AsrManager?
    private var models: AsrModels?

    private var accumulatedText: String = ""

    // MARK: - Initialization

    public init(version: ParakeetVersion = .v3) {
        self.version = version
        self.backend = version.backend
    }

    deinit {
        cleanup()
    }

    // MARK: - Public Methods

    /// Check if the Parakeet model is downloaded
    public func isModelDownloaded() -> Bool {
        // Check if models are already loaded
        return models != nil
    }

    /// Download the Parakeet model
    /// - Parameter progressHandler: Callback for download progress (0.0 to 1.0)
    /// - Returns: Task for the download operation
    public func downloadModel(progressHandler: @escaping (Double) -> Void) async throws -> Task<Void, Error> {
        return Task {
            do {
                let modelVersion: AsrModels.Version = version == .v2 ? .v2 : .v3
                let models = try await AsrModels.downloadAndLoad(version: modelVersion) { progress in
                    progressHandler(progress)
                }
                self.models = models
            } catch {
                throw TranscriptionError.modelDownloadFailed(error.localizedDescription)
            }
        }
    }

    /// Delete the downloaded model to free up storage
    public func deleteModel() throws {
        models = nil
        isInitialized = false
    }

    /// Get the model size in bytes
    public func getModelSize() -> UInt64? {
        // Models are approximately 400MB (v2) or 600MB (v3)
        switch version {
        case .v2:
            return 400 * 1024 * 1024
        case .v3:
            return 600 * 1024 * 1024
        }
    }

    // MARK: - TranscriptionEngine Protocol Methods

    public func initialize(language: String?) async throws {
        // Validate model is downloaded
        guard isModelDownloaded() else {
            throw TranscriptionError.modelNotLoaded
        }

        // Determine language
        let lang = language ?? "en"
        let normalizedLang = lang.components(separatedBy: "-").first ?? lang

        // Check if language is supported
        guard version.supportedLanguages.contains(normalizedLang) || version.supportedLanguages.contains(lang) else {
            throw TranscriptionError.unsupportedLanguage(lang)
        }

        self.currentLanguage = lang

        // Initialize FluidAudio AsrManager
        do {
            guard let models = self.models else {
                throw TranscriptionError.modelNotLoaded
            }

            let config = AsrManager.Config.default
            let manager = AsrManager(config: config)
            try await manager.initialize(models: models)
            self.asrManager = manager
            self.isInitialized = true
        } catch {
            throw TranscriptionError.audioProcessingFailed(error.localizedDescription)
        }
    }

    public func startTranscribing() async throws {
        guard isInitialized else {
            throw TranscriptionError.notInitialized
        }

        guard !isTranscribing else {
            return
        }

        // Clear accumulated state
        accumulatedText = ""
        isTranscribing = true

        // Start AsrManager transcription
        guard let manager = asrManager else {
            throw TranscriptionError.notInitialized
        }

        try await manager.startStreaming()
    }

    public func processAudio(_ audioBuffer: AVAudioPCMBuffer) async throws {
        guard isTranscribing else {
            throw TranscriptionError.audioProcessingFailed("Not currently transcribing")
        }

        guard let manager = asrManager else {
            throw TranscriptionError.notInitialized
        }

        // Convert buffer to samples format expected by FluidAudio
        let samples = convertBufferToSamples(audioBuffer)

        // Process audio and get partial results
        let result = try await manager.processAudio(samples)

        if let text = result.text, !text.isEmpty {
            // Report partial result
            let transcriptionResult = TranscriptionResult(
                text: text,
                isFinal: false,
                confidence: result.confidence,
                language: currentLanguage
            )
            onPartialResult?(transcriptionResult)
            accumulatedText = text
        }
    }

    public func stopTranscribing() async throws -> TranscriptionResult {
        guard isTranscribing else {
            return TranscriptionResult(text: "", isFinal: true, confidence: nil, language: currentLanguage)
        }

        guard let manager = asrManager else {
            throw TranscriptionError.notInitialized
        }

        let finalResult = try await manager.finalize()

        let result = TranscriptionResult(
            text: finalResult.text ?? accumulatedText,
            isFinal: true,
            confidence: finalResult.confidence,
            language: currentLanguage
        )

        onFinalResult?(result)
        isTranscribing = false

        return result
    }

    public func cancelTranscription() {
        // Stop the AsrManager if transcribing
        if isTranscribing, let manager = asrManager {
            Task {
                do {
                    _ = try await manager.finalize()
                } catch {
                    // Ignore errors during cancellation
                }
            }
        }

        accumulatedText = ""
        isTranscribing = false
    }

    public func cleanup() {
        cancelTranscription()
        asrManager = nil
        isInitialized = false
    }

    // MARK: - Private Methods

    private func convertBufferToSamples(_ buffer: AVAudioPCMBuffer) -> [Float] {
        // FluidAudio expects normalized Float samples
        guard let channelData = buffer.floatChannelData else {
            return []
        }

        let channelDataValue = channelData.pointee
        let channelDataValueArray = stride(
            from: 0,
            to: Int(buffer.frameLength),
            by: buffer.stride
        ).map { channelDataValue[$0] }

        return channelDataValueArray
    }
}

// MARK: - Model Information

extension ParakeetTranscriptionEngine {
    /// Get information about the Parakeet model
    public struct ModelInfo {
        public let version: ParakeetVersion
        public let isDownloaded: Bool
        public let size: UInt64?
        public let supportedLanguages: Set<String>

        public var sizeInMB: Double? {
            guard let size = size else { return nil }
            return Double(size) / (1024 * 1024)
        }
    }

    public func getModelInfo() -> ModelInfo {
        return ModelInfo(
            version: version,
            isDownloaded: isModelDownloaded(),
            size: getModelSize(),
            supportedLanguages: version.supportedLanguages
        )
    }
}
