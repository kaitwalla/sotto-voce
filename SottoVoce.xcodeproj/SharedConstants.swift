//
//  SharedConstants.swift
//  SottoVoce
//
//  Created by Kaitlyn Concilio on 3/7/26.
//

import Foundation

/// Constants shared across the application and extensions
public enum SharedConstants {
    /// The app group identifier for shared data between app and extensions
    public static let appGroupIdentifier = "group.com.sottovoce.shared"
    
    /// Maximum session duration in seconds (1 hour)
    public static let maxSessionDuration: TimeInterval = 3600
    
    /// Default sample rate for audio recording
    public static let defaultSampleRate: Double = 44100.0
    
    /// Default audio buffer duration
    public static let defaultBufferDuration: TimeInterval = 0.005
}
