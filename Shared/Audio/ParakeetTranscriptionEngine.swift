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

        var modelVersion: AsrModelVersion {
            switch self {
            case .v2: return .v2
            case .v3: return .v3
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

    public let version: ParakeetVersion
    private var currentLanguage: String?

    // FluidAudio components
    private var asrManager: AsrManager?
    private var models: AsrModels?

    private var audioBuffers: [AVAudioPCMBuffer] = []

    // MARK: - Initialization

    public init(version: ParakeetVersion = .v3) {
        self.version = version
        self.backend = version.backend
    }

    deinit {
        cleanup()
    }

    // MARK: - Private Helpers

    /// Get the shared app group container URL for storing models
    private func getSharedContainerURL() -> URL? {
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: SharedConstants.appGroupIdentifier)
    }

    /// Get the directory path where models should be stored
    private func getModelsDirectory() -> URL? {
        guard let sharedContainer = getSharedContainerURL() else {
            return nil
        }

        return sharedContainer
            .appendingPathComponent("Library")
            .appendingPathComponent("Application Support")
            .appendingPathComponent("FluidAudio")
            .appendingPathComponent("Models")
    }

    /// Get the path for a specific model version
    private func getModelPath() -> URL? {
        guard let modelsDir = getModelsDirectory() else {
            return nil
        }

        let modelName: String
        switch version {
        case .v2:
            modelName = "parakeet-tdt-0.6b-v2-coreml"
        case .v3:
            modelName = "parakeet-tdt-0.6b-v3-coreml"
        }

        return modelsDir.appendingPathComponent(modelName)
    }

    // MARK: - Public Methods

    /// Check if the Parakeet model is downloaded
    public func isModelDownloaded() -> Bool {
        // Check if models are already loaded in memory
        if models != nil {
            return true
        }

        // Check if models exist on disk
        guard let modelPath = getModelPath() else {
            return false
        }

        // Check if the model directory exists and contains the required compiled models
        // Note: .mlmodelc are directories containing the compiled CoreML models
        let fileManager = FileManager.default
        let requiredFiles = ["Preprocessor.mlmodelc", "Encoder.mlmodelc", "Decoder.mlmodelc", "JointDecision.mlmodelc"]

        for file in requiredFiles {
            let filePath = modelPath.appendingPathComponent(file)
            var isDirectory: ObjCBool = false
            if !fileManager.fileExists(atPath: filePath.path, isDirectory: &isDirectory) || !isDirectory.boolValue {
                return false
            }
        }

        return true
    }

    /// Load models from disk if they exist
    /// - Throws: TranscriptionError if models cannot be loaded
    public func loadModelsFromDisk() async throws {

        guard isModelDownloaded() else {
            throw TranscriptionError.modelNotLoaded
        }


        // Get the model directory path from shared container
        guard let modelPath = getModelPath() else {
            throw TranscriptionError.modelNotLoaded
        }


        // Verify the path exists
        let fileManager = FileManager.default
        if !fileManager.fileExists(atPath: modelPath.path) {
            throw TranscriptionError.modelNotLoaded
        }

        // List contents of model directory for debugging
        do {
            _ = try fileManager.contentsOfDirectory(atPath: modelPath.path)
        } catch {
        }

        // Load models from disk using FluidAudio
        do {
            let modelVersion = version.modelVersion
            let loadedModels = try await AsrModels.load(from: modelPath, version: modelVersion)
            self.models = loadedModels
        } catch {
            throw TranscriptionError.audioProcessingFailed("Failed to load models from disk: \(error.localizedDescription)")
        }
    }

    /// Download the Parakeet model
    /// - Parameter progressHandler: Callback for download progress (0.0 to 1.0)
    /// - Returns: Task for the download operation
    public func downloadModel(progressHandler: @escaping (Double) -> Void) async throws -> Task<Void, Error> {
        return Task {
            do {
                // Ensure the models directory exists in the shared container
                guard let modelsDir = getModelsDirectory() else {
                    throw TranscriptionError.modelDownloadFailed("Cannot access shared app group container")
                }

                // Create directory if it doesn't exist
                try FileManager.default.createDirectory(at: modelsDir, withIntermediateDirectories: true)

                let modelVersion = version.modelVersion

                // Note: FluidAudio's downloadAndLoad downloads to the default location
                // We need to download and then move to shared container
                let models = try await AsrModels.downloadAndLoad(version: modelVersion)
                self.models = models

                // Now copy the downloaded models to the shared container
                // FluidAudio downloads to ~/Library/Application Support/FluidAudio/Models by default
                // We need to find and copy those files to our shared container
                guard let appSupportDir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
                    throw TranscriptionError.modelDownloadFailed("Cannot access Application Support directory")
                }

                let modelName: String
                switch version {
                case .v2:
                    modelName = "parakeet-tdt-0.6b-v2-coreml"
                case .v3:
                    modelName = "parakeet-tdt-0.6b-v3-coreml"
                }

                let sourceModelPath = appSupportDir
                    .appendingPathComponent("FluidAudio")
                    .appendingPathComponent("Models")
                    .appendingPathComponent(modelName)

                let destModelPath = modelsDir.appendingPathComponent(modelName)

                // Remove existing model if it exists
                if FileManager.default.fileExists(atPath: destModelPath.path) {
                    try FileManager.default.removeItem(at: destModelPath)
                }

                // Copy to shared container
                try FileManager.default.copyItem(at: sourceModelPath, to: destModelPath)

                progressHandler(1.0) // Report completion
            } catch {
                throw TranscriptionError.modelDownloadFailed(error.localizedDescription)
            }
        }
    }

    /// Delete the downloaded model to free up storage
    public func deleteModel() throws {
        // Clear in-memory models
        models = nil
        isInitialized = false

        // Delete files from disk
        guard let modelPath = getModelPath() else {
            return // Nothing to delete if path doesn't exist
        }

        if FileManager.default.fileExists(atPath: modelPath.path) {
            try FileManager.default.removeItem(at: modelPath)
        }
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


        // Load models from disk if not already loaded
        if models == nil {
            try await loadModelsFromDisk()
        } else {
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

            let config = ASRConfig.default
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

        // Clear accumulated buffers
        audioBuffers = []
        isTranscribing = true
    }

    public func processAudio(_ audioBuffer: AVAudioPCMBuffer) async throws {
        guard isTranscribing else {
            throw TranscriptionError.audioProcessingFailed("Not currently transcribing")
        }

        // Accumulate audio buffers for final transcription
        audioBuffers.append(audioBuffer)

        // Log every 10 buffers to avoid spam
        if audioBuffers.count % 10 == 0 {
        }

        // For real-time partial results, we could transcribe the accumulated audio so far
        // but this would be expensive. For now, we'll only transcribe on stop.
    }

    public func stopTranscribing() async throws -> TranscriptionResult {

        guard isTranscribing else {
            return TranscriptionResult(text: "", isFinal: true, confidence: nil, language: currentLanguage)
        }

        guard let manager = asrManager else {
            throw TranscriptionError.notInitialized
        }


        // Concatenate all accumulated buffers into one
        let combinedBuffer = concatenateBuffers(audioBuffers)

        // Transcribe the complete audio
        let asrResult: ASRResult
        do {
            asrResult = try await manager.transcribe(combinedBuffer, source: .microphone)
        } catch {
            throw TranscriptionError.audioProcessingFailed(error.localizedDescription)
        }

        let result = TranscriptionResult(
            text: asrResult.text,
            isFinal: true,
            confidence: Double(asrResult.confidence),
            language: currentLanguage
        )

        onFinalResult?(result)

        isTranscribing = false
        audioBuffers = []

        return result
    }

    public func cancelTranscription() {
        audioBuffers = []
        isTranscribing = false
    }

    public func cleanup() {
        cancelTranscription()
        asrManager = nil
        isInitialized = false
    }

    // MARK: - Private Methods

    private func concatenateBuffers(_ buffers: [AVAudioPCMBuffer]) -> AVAudioPCMBuffer {
        guard !buffers.isEmpty else {
            // Return empty buffer with the expected format
            let format = AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000, channels: 1, interleaved: false)!
            return AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 0)!
        }

        let format = buffers[0].format
        let totalFrames = buffers.reduce(0) { $0 + $1.frameLength }


        guard let combinedBuffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: AVAudioFrameCount(totalFrames)) else {
            return buffers[0]
        }

        var offset: AVAudioFrameCount = 0
        for buffer in buffers {
            let frameCount = buffer.frameLength

            if let src = buffer.floatChannelData,
               let dst = combinedBuffer.floatChannelData {
                for channel in 0..<Int(format.channelCount) {
                    memcpy(dst[channel].advanced(by: Int(offset)),
                          src[channel],
                          Int(frameCount) * MemoryLayout<Float>.size)
                }
            } else {
            }

            offset += frameCount
        }

        combinedBuffer.frameLength = AVAudioFrameCount(totalFrames)
        return combinedBuffer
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
