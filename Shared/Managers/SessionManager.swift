import Foundation

/// Manages transcription session state across app and keyboard extension
public class SessionManager {
    public static let shared = SessionManager()

    private let defaults: UserDefaults?
    private let sessionKey = "activeTranscriptionSession"
    private let sessionTimestampKey = "sessionTimestamp"
    private let sessionTimeoutInterval: TimeInterval = 3600 // 1 hour

    private init() {
        defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
    }

    // MARK: - Public Methods

    /// Check if there's an active transcription session
    public var isSessionActive: Bool {
        guard let defaults = defaults,
              let timestamp = defaults.object(forKey: sessionTimestampKey) as? Date else {
            return false
        }

        // Check if session has expired
        let elapsed = Date().timeIntervalSince(timestamp)
        if elapsed > sessionTimeoutInterval {
            // Session expired, deactivate it
            deactivateSession()
            return false
        }

        return defaults.bool(forKey: sessionKey)
    }

    /// Activate a transcription session
    public func activateSession() {
        defaults?.set(true, forKey: sessionKey)
        defaults?.set(Date(), forKey: sessionTimestampKey)
    }

    /// Deactivate the transcription session
    public func deactivateSession() {
        defaults?.set(false, forKey: sessionKey)
        defaults?.removeObject(forKey: sessionTimestampKey)
    }

    /// Refresh the session timestamp to keep it alive
    public func refreshSession() {
        guard isSessionActive else { return }
        defaults?.set(Date(), forKey: sessionTimestampKey)
    }
}
