//
//  ProfileManager.swift
//  SottoVoce
//
//  Created by Kaitlyn Concilio on 3/7/26.
//

import Foundation

/// Manages transcription profiles including persistence and retrieval
public class ProfileManager {
    
    // MARK: - Properties
    
    private let userDefaults: UserDefaults
    private let profilesKey = "transcriptionProfiles"
    private let activeProfileIDKey = "activeProfileID"
    
    // MARK: - Initialization
    
    public init(suiteName: String? = nil) {
        if let suiteName = suiteName {
            self.userDefaults = UserDefaults(suiteName: suiteName) ?? .standard
        } else {
            self.userDefaults = .standard
        }
    }
    
    // MARK: - Profile Management
    
    /// Load all saved profiles
    /// - Returns: Array of profiles, empty if none exist
    public func loadProfiles() -> [TranscriptionProfile] {
        guard let data = userDefaults.data(forKey: profilesKey) else {
            return []
        }
        
        do {
            let decoder = JSONDecoder()
            return try decoder.decode([TranscriptionProfile].self, from: data)
        } catch {
            print("Error loading profiles: \(error)")
            return []
        }
    }
    
    /// Save a new profile
    /// - Parameter profile: The profile to save
    public func saveProfile(_ profile: TranscriptionProfile) {
        var profiles = loadProfiles()
        
        // Check if profile already exists
        if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[index] = profile
        } else {
            profiles.append(profile)
        }
        
        saveProfiles(profiles)
    }
    
    /// Update an existing profile
    /// - Parameter profile: The profile to update
    public func updateProfile(_ profile: TranscriptionProfile) {
        var profiles = loadProfiles()
        
        if let index = profiles.firstIndex(where: { $0.id == profile.id }) {
            profiles[index] = profile
            saveProfiles(profiles)
        }
    }
    
    /// Delete a profile
    /// - Parameter profile: The profile to delete
    public func deleteProfile(_ profile: TranscriptionProfile) {
        var profiles = loadProfiles()
        profiles.removeAll(where: { $0.id == profile.id })
        saveProfiles(profiles)
        
        // If the deleted profile was active, reset to default
        if getActiveProfileID() == profile.id {
            setActiveProfile(TranscriptionProfile.default)
        }
    }
    
    /// Delete all profiles (useful for testing)
    public func deleteAllProfiles() {
        userDefaults.removeObject(forKey: profilesKey)
        userDefaults.removeObject(forKey: activeProfileIDKey)
    }
    
    /// Get a profile by ID
    /// - Parameter id: The profile ID
    /// - Returns: The profile, or nil if not found
    public func getProfile(by id: UUID) -> TranscriptionProfile? {
        return loadProfiles().first(where: { $0.id == id })
    }
    
    // MARK: - Active Profile
    
    /// Get the currently active profile
    /// - Returns: The active profile, or the default profile if none is set
    public func getActiveProfile() -> TranscriptionProfile {
        guard let activeID = getActiveProfileID(),
              let profile = getProfile(by: activeID) else {
            return TranscriptionProfile.default
        }
        return profile
    }
    
    /// Set the active profile
    /// - Parameter profile: The profile to set as active
    public func setActiveProfile(_ profile: TranscriptionProfile) {
        userDefaults.set(profile.id.uuidString, forKey: activeProfileIDKey)
    }
    
    // MARK: - Private Methods
    
    private func saveProfiles(_ profiles: [TranscriptionProfile]) {
        do {
            let encoder = JSONEncoder()
            let data = try encoder.encode(profiles)
            userDefaults.set(data, forKey: profilesKey)
        } catch {
            print("Error saving profiles: \(error)")
        }
    }
    
    private func getActiveProfileID() -> UUID? {
        guard let uuidString = userDefaults.string(forKey: activeProfileIDKey) else {
            return nil
        }
        return UUID(uuidString: uuidString)
    }
}
