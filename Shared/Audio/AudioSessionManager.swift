import Foundation
import AVFoundation

/// Audio session modes
public enum AudioSessionMode {
    case recording
    case playback
}

/// Manages the AVAudioSession for the app and keyboard extension
public class AudioSessionManager {
    public static let shared = AudioSessionManager()

    private var audioSession: AVAudioSession {
        AVAudioSession.sharedInstance()
    }

    private let stateQueue = DispatchQueue(label: "com.sottov oce.audiosession")
    private var _isActive: Bool = false
    public var isActive: Bool {
        get { stateQueue.sync { _isActive } }
    }

    private func setActive(_ active: Bool) {
        stateQueue.sync { _isActive = active }
    }

    /// Callback for audio session interruptions
    public var onInterruption: ((AVAudioSession.InterruptionType) -> Void)?

    /// Callback for audio route changes
    public var onRouteChange: ((AVAudioSession.RouteChangeReason) -> Void)?

    private init() {
        setupNotifications()
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }

    // MARK: - Public Methods

    /// Activate the audio session with the specified mode
    /// - Parameter mode: The audio session mode (recording or playback)
    /// - Throws: Error if activation fails
    public func activate(mode: AudioSessionMode) throws {
        switch mode {
        case .recording:
            try activateRecordingSession()
        case .playback:
            try activatePlaybackSession()
        }
    }

    /// Deactivate the audio session
    public func deactivate() {
        do {
            try audioSession.setActive(false, options: .notifyOthersOnDeactivation)
            setActive(false)
        } catch {
            print("Failed to deactivate audio session: \(error)")
        }
    }

    /// Request microphone permission
    /// - Returns: The permission status
    public func requestMicrophonePermission() async -> Bool {
        if #available(iOS 17.0, *) {
            return await AVAudioApplication.requestRecordPermission()
        } else {
            return await withCheckedContinuation { continuation in
                audioSession.requestRecordPermission { granted in
                    continuation.resume(returning: granted)
                }
            }
        }
    }

    /// Check if microphone permission is granted
    /// - Returns: True if permission is granted
    public func hasMicrophonePermission() -> Bool {
        if #available(iOS 17.0, *) {
            return AVAudioApplication.shared.recordPermission == .granted
        } else {
            return audioSession.recordPermission == .granted
        }
    }

    // MARK: - Private Methods

    private func activateRecordingSession() throws {
        // Configure for recording with playback capability
        try audioSession.setCategory(
            .playAndRecord,
            mode: .default,
            options: [.defaultToSpeaker, .allowBluetoothA2DP]
        )

        // Set preferred sample rate to 16kHz for transcription
        try audioSession.setPreferredSampleRate(16000.0)

        // Set preferred I/O buffer duration for low latency
        try audioSession.setPreferredIOBufferDuration(0.005)

        // Activate the session
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        setActive(true)
    }

    private func activatePlaybackSession() throws {
        // Configure for playback only
        try audioSession.setCategory(.playback, mode: .default)

        // Activate the session
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        // Don't set isActive for playback mode (only for recording)
    }

    private func setupNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleInterruption),
            name: AVAudioSession.interruptionNotification,
            object: audioSession
        )

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRouteChange),
            name: AVAudioSession.routeChangeNotification,
            object: audioSession
        )
    }

    @objc private func handleInterruption(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let typeValue = userInfo[AVAudioSessionInterruptionTypeKey] as? UInt,
              let type = AVAudioSession.InterruptionType(rawValue: typeValue) else {
            return
        }

        onInterruption?(type)

        switch type {
        case .began:
            // Interruption began - pause recording if active
            setActive(false)
        case .ended:
            // Interruption ended - may resume
            guard let optionsValue = userInfo[AVAudioSessionInterruptionOptionKey] as? UInt else {
                return
            }
            let options = AVAudioSession.InterruptionOptions(rawValue: optionsValue)
            if options.contains(.shouldResume) {
                // Resume the session
                do {
                    try audioSession.setActive(true)
                    setActive(true)
                } catch {
                    print("Failed to resume audio session after interruption: \(error)")
                }
            }
        @unknown default:
            break
        }
    }

    @objc private func handleRouteChange(notification: Notification) {
        guard let userInfo = notification.userInfo,
              let reasonValue = userInfo[AVAudioSessionRouteChangeReasonKey] as? UInt,
              let reason = AVAudioSession.RouteChangeReason(rawValue: reasonValue) else {
            return
        }

        onRouteChange?(reason)

        switch reason {
        case .newDeviceAvailable:
            // New audio device connected (e.g., headphones)
            break
        case .oldDeviceUnavailable:
            // Audio device disconnected
            if let previousRoute = userInfo[AVAudioSessionRouteChangePreviousRouteKey] as? AVAudioSessionRouteDescription {
                // Check if headphones were unplugged
                for output in previousRoute.outputs {
                    if output.portType == .headphones || output.portType == .bluetoothA2DP {
                        // Pause or adjust audio playback if needed
                        break
                    }
                }
            }
        default:
            break
        }
    }
}
