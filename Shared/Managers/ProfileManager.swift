import Foundation

/// Manages transcription profiles with shared UserDefaults for access across app and keyboard extension
public class ProfileManager {
    /// Shared singleton instance
    public static let shared = ProfileManager()

    private let userDefaults: UserDefaults
    private let profilesKey = SharedConstants.Keys.profiles
    private let activeProfileIDKey = SharedConstants.Keys.activeProfileID

    // In-memory cache for performance
    private var cachedProfiles: [TranscriptionProfile]?
    private let cacheQueue = DispatchQueue(label: "com.sottovocce.profilemanager.cache", attributes: .concurrent)

    /// Initialize with a specific UserDefaults suite name (useful for testing)
    public init(suiteName: String? = SharedConstants.appGroupIdentifier) {
        if let suiteName = suiteName,
           let defaults = UserDefaults(suiteName: suiteName) {
            self.userDefaults = defaults
        } else {
            self.userDefaults = UserDefaults.standard
        }
    }

    // MARK: - Load/Save

    /// Loads all saved profiles from UserDefaults (with caching)
    public func loadProfiles() -> [TranscriptionProfile] {
        return cacheQueue.sync {
            // Return cached profiles if available
            if let cached = cachedProfiles {
                return ensureDefaultProfileExists(in: cached)
            }

            // Load from disk
            guard let data = userDefaults.data(forKey: profilesKey) else {
                // No profiles saved yet - return just the default profile
                let defaultProfiles = [TranscriptionProfile.default]
                cachedProfiles = defaultProfiles
                // Save it so it persists
                cacheQueue.sync(flags: .barrier) {
                    self.saveProfilesInternal(defaultProfiles)
                }
                return defaultProfiles
            }

            do {
                let profiles = try JSONDecoder().decode([TranscriptionProfile].self, from: data)
                let profilesWithDefault = ensureDefaultProfileExists(in: profiles)
                cachedProfiles = profilesWithDefault

                // If we added the default profile, save it
                if profiles.count != profilesWithDefault.count {
                    cacheQueue.sync(flags: .barrier) {
                        self.saveProfilesInternal(profilesWithDefault)
                    }
                }

                return profilesWithDefault
            } catch {
                // On error, return just the default profile
                let defaultProfiles = [TranscriptionProfile.default]
                cachedProfiles = defaultProfiles
                return defaultProfiles
            }
        }
    }

    /// Ensures the default profile exists in the list, adding it if necessary
    private func ensureDefaultProfileExists(in profiles: [TranscriptionProfile]) -> [TranscriptionProfile] {
        // Check if default profile already exists
        if profiles.contains(where: { $0.id == TranscriptionProfile.default.id }) {
            return profiles
        }

        // Add default profile at the beginning
        return [TranscriptionProfile.default] + profiles
    }

    /// Saves all profiles to UserDefaults and updates cache
    private func saveProfiles(_ profiles: [TranscriptionProfile]) {
        cacheQueue.async(flags: .barrier) {
            self.saveProfilesInternal(profiles)
        }
    }

    /// Internal save method that must be called from within cacheQueue
    private func saveProfilesInternal(_ profiles: [TranscriptionProfile]) {
        do {
            let data = try JSONEncoder().encode(profiles)
            self.userDefaults.set(data, forKey: self.profilesKey)
            // Update cache immediately after successful save
            self.cachedProfiles = profiles
        } catch {
        }
    }

    /// Invalidates the cache (useful for testing or external changes)
    func invalidateCache() {
        cacheQueue.async(flags: .barrier) {
            self.cachedProfiles = nil
        }
    }

    // MARK: - Active Profile

    /// Gets the currently active profile, or returns default if none set
    public func getActiveProfile() -> TranscriptionProfile {
        guard let activeIDString = userDefaults.string(forKey: activeProfileIDKey),
              let activeID = UUID(uuidString: activeIDString),
              let profile = getProfile(by: activeID) else {
            return .default
        }

        return profile
    }

    /// Sets the active profile
    public func setActiveProfile(_ profile: TranscriptionProfile) {
        userDefaults.set(profile.id.uuidString, forKey: activeProfileIDKey)
    }

    // MARK: - CRUD Operations

    /// Saves a new profile or adds it to the list if it doesn't exist
    func saveProfile(_ profile: TranscriptionProfile) {
        var profiles = loadProfiles()

        // Check if profile already exists
        if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[index] = profile
        } else {
            profiles.append(profile)
        }

        saveProfiles(profiles)
    }

    /// Gets a profile by ID
    func getProfile(by id: UUID) -> TranscriptionProfile? {
        let profiles = loadProfiles()
        return profiles.first(where: { $0.id == id })
    }

    /// Updates an existing profile
    func updateProfile(_ profile: TranscriptionProfile) {
        var profiles = loadProfiles()

        guard let index = profiles.firstIndex(where: { $0.id == profile.id }) else {
            return
        }

        profiles[index] = profile
        saveProfiles(profiles)
    }

    /// Deletes a profile (cannot delete the default profile)
    func deleteProfile(_ profile: TranscriptionProfile) {
        // Prevent deletion of the built-in default profile
        if profile.id == TranscriptionProfile.default.id {
            return
        }

        var profiles = loadProfiles()
        profiles.removeAll(where: { $0.id == profile.id })
        saveProfiles(profiles)

        // Clear active profile if we just deleted it
        if userDefaults.string(forKey: activeProfileIDKey) == profile.id.uuidString {
            userDefaults.removeObject(forKey: activeProfileIDKey)
        }
    }

    /// Deletes all profiles (useful for testing)
    func deleteAllProfiles() {
        userDefaults.removeObject(forKey: profilesKey)
        userDefaults.removeObject(forKey: activeProfileIDKey)
        invalidateCache()
    }

    // MARK: - Helper Methods

    /// Creates a duplicate of the given profile with a new ID
    func duplicateProfile(_ profile: TranscriptionProfile) -> TranscriptionProfile {
        let newProfile = TranscriptionProfile(
            id: UUID(),
            name: "\(profile.name) (Copy)",
            capitalizationStyle: profile.capitalizationStyle,
            punctuationStyle: profile.punctuationStyle,
            lineBreakStyle: profile.lineBreakStyle,
            codeFormatting: profile.codeFormatting,
            customWords: profile.customWords,
            textReplacements: profile.textReplacements,
            prompt: profile.prompt
        )

        saveProfile(newProfile)
        return newProfile
    }

    // MARK: - Import/Export

    /// Export result with metadata
    public struct ProfileExportData: Codable {
        let version: String
        let exportDate: Date
        let profiles: [TranscriptionProfile]

        public init(profiles: [TranscriptionProfile]) {
            self.version = "1.0"
            self.exportDate = Date()
            self.profiles = profiles
        }
    }

    /// Import conflict resolution strategy
    public enum ImportConflictResolution {
        case replace        // Replace existing profile with same name
        case keepBoth       // Add imported profile with " (Imported)" suffix
        case skip           // Skip importing this profile
    }

    /// Import conflict information
    public struct ImportConflict {
        public let importedProfile: TranscriptionProfile
        public let existingProfile: TranscriptionProfile

        public init(importedProfile: TranscriptionProfile, existingProfile: TranscriptionProfile) {
            self.importedProfile = importedProfile
            self.existingProfile = existingProfile
        }
    }

    /// Exports all profiles to JSON data (including default profile)
    public func exportProfiles() throws -> Data {
        let profiles = loadProfiles()

        let exportData = ProfileExportData(profiles: profiles)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        return try encoder.encode(exportData)
    }

    /// Exports specific profiles to JSON data
    public func exportProfiles(_ profiles: [TranscriptionProfile]) throws -> Data {
        let exportData = ProfileExportData(profiles: profiles)

        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dateEncodingStrategy = .iso8601

        return try encoder.encode(exportData)
    }

    /// Detects conflicts before importing
    public func detectImportConflicts(from data: Data) throws -> [ImportConflict] {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let exportData = try decoder.decode(ProfileExportData.self, from: data)
        let existingProfiles = loadProfiles()

        var conflicts: [ImportConflict] = []

        for importedProfile in exportData.profiles {
            // Check for name conflicts (case-insensitive)
            if let existingProfile = existingProfiles.first(where: {
                $0.name.lowercased() == importedProfile.name.lowercased()
            }) {
                conflicts.append(ImportConflict(
                    importedProfile: importedProfile,
                    existingProfile: existingProfile
                ))
            }
        }

        return conflicts
    }

    /// Imports profiles from JSON data with conflict resolution
    /// - Parameters:
    ///   - data: The JSON data containing exported profiles
    ///   - conflictResolutions: Dictionary mapping profile name to resolution strategy
    /// - Returns: Number of profiles successfully imported
    @discardableResult
    public func importProfiles(
        from data: Data,
        conflictResolutions: [String: ImportConflictResolution] = [:]
    ) throws -> Int {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601

        let exportData = try decoder.decode(ProfileExportData.self, from: data)
        var existingProfiles = loadProfiles()
        var importedCount = 0

        for var importedProfile in exportData.profiles {
            // Check for name conflicts
            if let existingProfile = existingProfiles.first(where: {
                $0.name.lowercased() == importedProfile.name.lowercased()
            }) {
                // Handle conflict based on resolution strategy
                let resolution = conflictResolutions[importedProfile.name] ?? .keepBoth

                switch resolution {
                case .replace:
                    // Replace existing profile (keep original ID)
                    importedProfile.id = existingProfile.id
                    if let index = existingProfiles.firstIndex(where: { $0.id == existingProfile.id }) {
                        existingProfiles[index] = importedProfile
                        importedCount += 1
                    }

                case .keepBoth:
                    // Add with new ID and modified name
                    importedProfile.id = UUID()
                    importedProfile.name = "\(importedProfile.name) (Imported)"
                    existingProfiles.append(importedProfile)
                    importedCount += 1

                case .skip:
                    // Do nothing, skip this profile
                    continue
                }
            } else {
                // No conflict, add directly with new ID to avoid collisions
                importedProfile.id = UUID()
                existingProfiles.append(importedProfile)
                importedCount += 1
            }
        }

        // Save all profiles if any were imported
        if importedCount > 0 {
            saveProfiles(existingProfiles)
        }

        return importedCount
    }
}
