//
//  AudioInputHandler.swift
//  SottoVoce
//
//  Created by Kaitlyn Concilio on 3/7/26.
//

import AVFoundation
import Foundation

/// Handles audio input for transcription
public class AudioInputHandler {
    
    // MARK: - Types
    
    public enum AudioInputError: LocalizedError {
        case sessionNotActive
        case alreadyRecording
        case engineStartFailed(String)
        case audioFormatError
        
        public var errorDescription: String? {
            switch self {
            case .sessionNotActive:
                return "Audio session is not active"
            case .alreadyRecording:
                return "Already recording"
            case .engineStartFailed(let reason):
                return "Failed to start audio engine: \(reason)"
            case .audioFormatError:
                return "Invalid audio format"
            }
        }
    }
    
    // MARK: - Properties
    
    private let audioEngine = AVAudioEngine()
    private let inputNode: AVAudioInputNode
    
    public private(set) var isRecording = false
    
    /// Callback for audio buffer data
    public var onAudioBuffer: ((AVAudioPCMBuffer) -> Void)?
    
    /// The audio format being used (16kHz mono 16-bit PCM)
    public var audioFormat: AVAudioFormat {
        return AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: 16000.0,
            channels: 1,
            interleaved: false
        )!
    }
    
    // MARK: - Initialization
    
    public init() {
        inputNode = audioEngine.inputNode
    }
    
    // MARK: - Recording Control
    
    /// Start recording audio
    /// - Throws: AudioInputError if recording cannot be started
    public func startRecording() throws {
        // Check if audio session is active
        let session = AVAudioSession.sharedInstance()
        guard session.isOtherAudioPlaying == false || session.category == .playAndRecord else {
            throw AudioInputError.sessionNotActive
        }
        
        guard !isRecording else {
            throw AudioInputError.alreadyRecording
        }
        
        // Configure audio format
        guard let format = AVAudioFormat(
            commonFormat: .pcmFormatInt16,
            sampleRate: 16000.0,
            channels: 1,
            interleaved: false
        ) else {
            throw AudioInputError.audioFormatError
        }
        
        // Install tap on input node
        inputNode.installTap(
            onBus: 0,
            bufferSize: 1024,
            format: format
        ) { [weak self] buffer, time in
            self?.onAudioBuffer?(buffer)
        }
        
        // Start the audio engine
        do {
            try audioEngine.start()
            isRecording = true
        } catch {
            inputNode.removeTap(onBus: 0)
            throw AudioInputError.engineStartFailed(error.localizedDescription)
        }
    }
    
    /// Stop recording audio
    public func stopRecording() {
        guard isRecording else { return }
        
        inputNode.removeTap(onBus: 0)
        audioEngine.stop()
        isRecording = false
    }
    
    deinit {
        stopRecording()
    }
}
