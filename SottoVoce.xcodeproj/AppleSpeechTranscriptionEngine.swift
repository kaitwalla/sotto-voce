//
//  AppleSpeechTranscriptionEngine.swift
//  SottoVoce
//
//  Created by Kaitlyn Concilio on 3/7/26.
//

import AVFoundation
import Speech
import Foundation

/// Transcription engine using Apple's Speech framework
public class AppleSpeechTranscriptionEngine: TranscriptionEngine {
    
    // MARK: - Properties
    
    public let backend: TranscriptionBackend = .appleSpeech
    public private(set) var isInitialized = false
    public private(set) var isTranscribing = false
    
    public var onPartialResult: ((TranscriptionResult) -> Void)?
    public var onFinalResult: ((TranscriptionResult) -> Void)?
    
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let speechRecognizer: SFSpeechRecognizer
    private var currentLanguage: String
    private var accumulatedText = ""
    
    // MARK: - Initialization
    
    public init(language: String = Locale.current.language.languageCode?.identifier ?? "en") {
        self.currentLanguage = language
        self.speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: language)) ?? SFSpeechRecognizer()!
    }
    
    // MARK: - TranscriptionEngine Methods
    
    public func initialize(language: String?) async throws {
        // Request authorization
        let authStatus = await requestAuthorization()
        
        guard authStatus == .authorized else {
            throw TranscriptionError.permissionDenied
        }
        
        // Update language if provided
        if let language = language {
            self.currentLanguage = language
        }
        
        // Verify the language is supported
        guard speechRecognizer.isAvailable else {
            throw TranscriptionError.initializationFailed("Speech recognizer not available")
        }
        
        isInitialized = true
    }
    
    public func startTranscribing() async throws {
        guard isInitialized else {
            throw TranscriptionError.notInitialized
        }
        
        guard !isTranscribing else {
            throw TranscriptionError.alreadyTranscribing
        }
        
        // Create recognition request
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            throw TranscriptionError.initializationFailed("Unable to create recognition request")
        }
        
        recognitionRequest.shouldReportPartialResults = true
        
        // Reset accumulated text
        accumulatedText = ""
        
        // Start recognition task
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }
            
            if let result = result {
                let text = result.bestTranscription.formattedString
                self.accumulatedText = text
                
                let transcriptionResult = TranscriptionResult(
                    text: text,
                    isFinal: result.isFinal,
                    confidence: nil
                )
                
                if result.isFinal {
                    self.onFinalResult?(transcriptionResult)
                } else {
                    self.onPartialResult?(transcriptionResult)
                }
            }
            
            if error != nil || result?.isFinal == true {
                self.recognitionRequest?.endAudio()
            }
        }
        
        isTranscribing = true
    }
    
    public func stopTranscribing() async throws -> TranscriptionResult {
        guard isTranscribing else {
            throw TranscriptionError.notTranscribing
        }
        
        recognitionRequest?.endAudio()
        recognitionTask?.cancel()
        
        isTranscribing = false
        
        let result = TranscriptionResult(
            text: accumulatedText,
            isFinal: true,
            confidence: nil
        )
        
        recognitionRequest = nil
        recognitionTask = nil
        
        return result
    }
    
    public func processAudio(_ buffer: AVAudioPCMBuffer) async throws {
        guard isTranscribing else {
            throw TranscriptionError.notTranscribing
        }
        
        recognitionRequest?.append(buffer)
    }
    
    public func cleanup() {
        recognitionTask?.cancel()
        recognitionRequest = nil
        recognitionTask = nil
        isTranscribing = false
    }
    
    // MARK: - Private Methods
    
    private func requestAuthorization() async -> SFSpeechRecognizerAuthorizationStatus {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
    }
    
    deinit {
        cleanup()
    }
}
