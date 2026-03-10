//
//  AudioSessionManager.swift
//  SottoVoce
//
//  Created by Kaitlyn Concilio on 3/7/26.
//

import AVFoundation
import Foundation

/// Manages the audio session for recording and playback
public class AudioSessionManager {
    
    // MARK: - Types
    
    public enum Mode {
        case recording
        case playback
        case inactive
    }
    
    public enum AudioSessionError: LocalizedError {
        case activationFailed(String)
        case deactivationFailed(String)
        case configurationFailed(String)
        
        public var errorDescription: String? {
            switch self {
            case .activationFailed(let reason):
                return "Audio session activation failed: \(reason)"
            case .deactivationFailed(let reason):
                return "Audio session deactivation failed: \(reason)"
            case .configurationFailed(let reason):
                return "Audio session configuration failed: \(reason)"
            }
        }
    }
    
    // MARK: - Singleton
    
    public static let shared = AudioSessionManager()
    
    // MARK: - Properties
    
    private let session = AVAudioSession.sharedInstance()
    public private(set) var isActive = false
    public private(set) var currentMode: Mode = .inactive
    
    /// Callback for interruption events (e.g., phone calls)
    public var onInterruption: ((AVAudioSession.InterruptionType) -> Void)?
    
    /// Callback for route changes (e.g., headphones plugged/unplugged)
    public var onRouteChange: ((AVAudioSession.RouteChangeReason) -> Void)?
    
    // MARK: - Initialization
    
    private init() {
        setupNotifications()
    }
    
    // MARK: - Public Methods
    
    /// Activate the audio session for the specified mode
    /// - Parameter mode: The audio mode (recording or playback)
    /// - Throws: AudioSessionError if activation fails
    public func activate(mode: Mode) throws {
        do {
            switch mode {
            case .recording:
                try session.setCategory(
                    .playAndRecord,
                    mode: .default,
                    options: [.defaultToSpeaker, .allowBluetooth, .allowBluetoothA2DP]
                )
                try session.setPreferredSampleRate(44100.0)
                try session.setPreferredIOBufferDuration(0.005)
                
            case .playback:
                try session.setCategory(.playback, mode: .default)
                
            case .inactive:
                return
            }
            
            try session.setActive(true)
            isActive = true
            currentMode = mode
            
        } catch {
            throw AudioSessionError.activationFailed(error.localizedDescription)
        }
    }
    
    /// Deactivate the audio session
    public func deactivate() {
        do {
            try session.setActive(false, options: .notifyOthersOnDeactivation)
            isActive = false
            currentMode = .inactive
        } catch {
            print("Error deactivating audio session: \(error)")
        }
    }
    
    /// Request microphone permission
    /// - Returns: True if permission is granted
    public func requestMicrophonePermission() async -> Bool {
        await withCheckedContinuation { continuation in
            session.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }
    
    /// Check if microphone permission is granted
    public var hasMicrophonePermission: Bool {
        return session.recordPermission == .granted
    }
    
    // MARK: - Private Methods
    
    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption),
            name: AVAudioSession.interruptionNotification,
            object: session
        )
        
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRouteChange),
            name: AVAudioSession.routeChangeNotification,
            object: session
        )
    }
    
    @objc private func handleInterruption(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
            return
        }
        
        onInterruption?(type)
    }
    
    @objc private func handleRouteChange(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let reasonValue = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue) else {
            return
        }
        
        onRouteChange?(reason)
    }
    
    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}
