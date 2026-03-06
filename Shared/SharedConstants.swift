import Foundation

/// Shared constants used by both the main app and keyboard extension
struct SharedConstants {
    /// App Group identifier for sharing data between targets
    static let appGroupIdentifier = "group.dev.kait.sottovocce"

    /// UserDefaults suite for shared storage
    static var sharedDefaults: UserDefaults? {
        UserDefaults(suiteName: appGroupIdentifier)
    }

    /// Keys for UserDefaults
    struct Keys {
        static let activeProfileID = "activeProfileID"
        static let profiles = "profiles"
        static let sessionActive = "sessionActive"
    }
}
