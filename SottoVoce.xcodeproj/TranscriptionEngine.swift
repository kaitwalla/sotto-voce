//
//  TranscriptionEngine.swift
//  SottoVoce
//
//  Created by Kaitlyn Concilio on 3/7/26.
//

import Foundation

// MARK: - Transcription Backend

/// Represents different transcription backend options
public enum TranscriptionBackend: String, Codable, CaseIterable {
    case appleSpeech
    case parakeet
    
    public var displayName: String {
        switch self {
        case .appleSpeech:
            return "Apple Speech"
        case .parakeet:
            return "Parakeet"
        }
    }
    
    public var requiresDownload: Bool {
        switch self {
        case .appleSpeech:
            return false
        case .parakeet:
            return true
        }
    }
}

// MARK: - Transcription Result

/// Represents a transcription result from any backend
public struct TranscriptionResult {
    public let text: String
    public let isFinal: Bool
    public let confidence: Double?
    public let timestamp: Date
    
    public init(text: String, isFinal: Bool, confidence: Double? = nil, timestamp: Date = Date()) {
        self.text = text
        self.isFinal = isFinal
        self.confidence = confidence
        self.timestamp = timestamp
    }
}

// MARK: - Transcription Error

/// Errors that can occur during transcription
public enum TranscriptionError: LocalizedError {
    case notInitialized
    case notTranscribing
    case alreadyTranscribing
    case initializationFailed(String)
    case processingFailed(String)
    case permissionDenied
    case unsupportedLanguage(String)
    
    public var errorDescription: String? {
        switch self {
        case .notInitialized:
            return "Transcription engine is not initialized"
        case .notTranscribing:
            return "Not currently transcribing"
        case .alreadyTranscribing:
            return "Already transcribing"
        case .initializationFailed(let reason):
            return "Failed to initialize transcription engine: \(reason)"
        case .processingFailed(let reason):
            return "Failed to process audio: \(reason)"
        case .permissionDenied:
            return "Speech recognition permission denied"
        case .unsupportedLanguage(let language):
            return "Unsupported language: \(language)"
        }
    }
}

// MARK: - Transcription Engine Protocol

/// Protocol for transcription engines
public protocol TranscriptionEngine: AnyObject {
    /// The backend type
    var backend: TranscriptionBackend { get }
    
    /// Whether the engine is initialized
    var isInitialized: Bool { get }
    
    /// Whether the engine is currently transcribing
    var isTranscribing: Bool { get }
    
    /// Callback for partial transcription results
    var onPartialResult: ((TranscriptionResult) -> Void)? { get set }
    
    /// Callback for final transcription results
    var onFinalResult: ((TranscriptionResult) -> Void)? { get set }
    
    /// Initialize the engine with the specified language
    /// - Parameter language: Language code (e.g., "en-US"), or nil for default
    func initialize(language: String?) async throws
    
    /// Start transcribing
    func startTranscribing() async throws
    
    /// Stop transcribing and return the final result
    /// - Returns: The final transcription result
    func stopTranscribing() async throws -> TranscriptionResult
    
    /// Process audio data
    /// - Parameter buffer: Audio buffer to process
    func processAudio(_ buffer: AVAudioPCMBuffer) async throws
    
    /// Clean up resources
    func cleanup()
}

import AVFoundation
