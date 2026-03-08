import Foundation
import AVFoundation

/// Errors that can occur during audio input
public enum AudioInputError: Error, LocalizedError {
    case sessionNotActive
    case alreadyRecording
    case engineStartFailed(String)
    case formatConversionFailed
    case noInputNode

    public var errorDescription: String? {
        switch self {
        case .sessionNotActive:
            return "Audio session is not active"
        case .alreadyRecording:
            return "Already recording"
        case .engineStartFailed(let reason):
            return "Failed to start audio engine: \(reason)"
        case .formatConversionFailed:
            return "Failed to convert audio format"
        case .noInputNode:
            return "No audio input node available"
        }
    }
}

/// Handles audio input from the microphone
public class AudioInputHandler {
    private let audioEngine = AVAudioEngine()
    private var inputNode: AVAudioInputNode?

    public private(set) var isRecording: Bool = false

    /// The audio format (16kHz mono, Float32 PCM)
    /// Note: Using Float32 for compatibility with ML models (Parakeet expects Float32)
    public var audioFormat: AVAudioFormat {
        // Return the desired format: 16kHz, mono, Float32 PCM
        return AVAudioFormat(commonFormat: .pcmFormatFloat32, sampleRate: 16000.0, channels: 1, interleaved: false)!
    }

    /// Callback for audio buffers
    public var onAudioBuffer: ((AVAudioPCMBuffer) -> Void)?

    public init() {
        // Initialization
    }

    deinit {
        stopRecording()
    }

    // MARK: - Public Methods

    /// Start recording audio from the microphone
    /// - Throws: AudioInputError if recording cannot be started
    public func startRecording() throws {
        guard !isRecording else {
            throw AudioInputError.alreadyRecording
        }

        // Verify audio session is active
        guard AudioSessionManager.shared.isActive else {
            throw AudioInputError.sessionNotActive
        }

        // Get input node
        inputNode = audioEngine.inputNode
        guard let inputNode = inputNode else {
            throw AudioInputError.noInputNode
        }

        // Get hardware format
        let hardwareFormat = inputNode.inputFormat(forBus: 0)

        // Create converter to 16kHz mono format
        guard let converter = AVAudioConverter(from: hardwareFormat, to: audioFormat) else {
            throw AudioInputError.formatConversionFailed
        }

        // Install tap on input node
        let bufferSize: AVAudioFrameCount = 1024
        inputNode.installTap(onBus: 0, bufferSize: bufferSize, format: hardwareFormat) { [weak self] (buffer, time) in
            guard let self = self else { return }

            // Convert to desired format
            guard let convertedBuffer = AVAudioPCMBuffer(pcmFormat: self.audioFormat, frameCapacity: AVAudioFrameCount(Double(buffer.frameLength) * (16000.0 / hardwareFormat.sampleRate))) else {
                return
            }

            var error: NSError?
            converter.convert(to: convertedBuffer, error: &error) { inNumPackets, outStatus in
                outStatus.pointee = .haveData
                return buffer
            }

            if error == nil {
                self.onAudioBuffer?(convertedBuffer)
            }
        }

        // Prepare and start engine
        audioEngine.prepare()

        do {
            try audioEngine.start()
            isRecording = true
        } catch {
            throw AudioInputError.engineStartFailed(error.localizedDescription)
        }
    }

    /// Stop recording audio
    public func stopRecording() {
        guard isRecording else { return }

        // Remove tap
        inputNode?.removeTap(onBus: 0)

        // Stop engine
        audioEngine.stop()

        isRecording = false
    }
}
