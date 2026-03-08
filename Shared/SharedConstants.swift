import Foundation

/// Shared constants used by both the main app and keyboard extension
public struct SharedConstants {
    /// App Group identifier for sharing data between targets
    public static let appGroupIdentifier = "group.dev.kait.sottovocce"

    /// UserDefaults suite for shared storage
    public static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupIdentifier)
    }

    /// Keys for UserDefaults
    public struct Keys {
        public static let activeProfileID = "activeProfileID"
        public static let profiles = "profiles"
        public static let sessionActive = "sessionActive"
    }
}
