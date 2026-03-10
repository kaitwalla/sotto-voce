//
//  SessionManager.swift
//  SottoVoce
//
//  Created by Kaitlyn Concilio on 3/7/26.
//

import Foundation

/// Manages transcription session state across the app and extensions
public class SessionManager {
    
    // MARK: - Singleton
    
    public static let shared = SessionManager()
    
    // MARK: - Properties
    
    private let userDefaults: UserDefaults?
    private let sessionActiveKey = "activeTranscriptionSession"
    private let sessionTimestampKey = "sessionTimestamp"
    
    // MARK: - Initialization
    
    private init() {
        self.userDefaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
    }
    
    // MARK: - Session State
    
    /// Check if a transcription session is currently active
    public var isSessionActive: Bool {
        guard let userDefaults = userDefaults else { return false }
        
        let isActive = userDefaults.bool(forKey: sessionActiveKey)
        
        // Check if session has expired
        if isActive {
            let timestamp = userDefaults.double(forKey: sessionTimestampKey)
            let now = Date().timeIntervalSince1970
            
            // Session expires after max duration
            if now - timestamp > SharedConstants.maxSessionDuration {
                deactivateSession()
                return false
            }
        }
        
        return isActive
    }
    
    /// Activate a new transcription session
    public func activateSession() {
        guard let userDefaults = userDefaults else { return }
        
        userDefaults.set(true, forKey: sessionActiveKey)
        userDefaults.set(Date().timeIntervalSince1970, forKey: sessionTimestampKey)
    }
    
    /// Deactivate the current transcription session
    public func deactivateSession() {
        guard let userDefaults = userDefaults else { return }
        
        userDefaults.set(false, forKey: sessionActiveKey)
        userDefaults.removeObject(forKey: sessionTimestampKey)
    }
    
    /// Refresh the session timestamp (extend the session)
    public func refreshSession() {
        guard let userDefaults = userDefaults else { return }
        
        if isSessionActive {
            userDefaults.set(Date().timeIntervalSince1970, forKey: sessionTimestampKey)
        }
    }
    
    /// Get the current session timestamp
    public var sessionTimestamp: Date? {
        guard let userDefaults = userDefaults else { return nil }
        
        let timestamp = userDefaults.double(forKey: sessionTimestampKey)
        guard timestamp > 0 else { return nil }
        
        return Date(timeIntervalSince1970: timestamp)
    }
}
