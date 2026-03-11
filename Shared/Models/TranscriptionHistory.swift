//
//  TranscriptionHistory.swift
//  SottoVoce
//
//  Model for storing transcription history entries
//

import Foundation

/// Represents a single transcription in the history
struct TranscriptionHistoryEntry: Codable, Identifiable, Equatable {
    /// Unique identifier for this entry
    let id: UUID

    /// The transcribed text
    let text: String

    /// When this transcription was created
    let timestamp: Date

    /// Profile used for this transcription (name for reference)
    let profileName: String

    /// Optional profile ID (if profile still exists)
    let profileID: UUID?

    /// Confidence score (0.0-1.0) if available
    let confidence: Double?

    /// Duration of the recording in seconds
    let duration: TimeInterval?

    /// Backend used (apple/parakeet)
    let backend: String

    init(
        id: UUID = UUID(),
        text: String,
        timestamp: Date = Date(),
        profileName: String,
        profileID: UUID? = nil,
        confidence: Double? = nil,
        duration: TimeInterval? = nil,
        backend: String = "apple"
    ) {
        self.id = id
        self.text = text
        self.timestamp = timestamp
        self.profileName = profileName
        self.profileID = profileID
        self.confidence = confidence
        self.duration = duration
        self.backend = backend
    }

    /// Human-readable timestamp (e.g., "2 hours ago", "Yesterday")
    var relativeTimestamp: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .full
        return formatter.localizedString(for: timestamp, relativeTo: Date())
    }

    /// Formatted timestamp (e.g., "Mar 7, 2026 at 2:30 PM")
    var formattedTimestamp: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        return formatter.string(from: timestamp)
    }

    /// Preview text (first 100 characters)
    var preview: String {
        if text.count <= 100 {
            return text
        }
        return String(text.prefix(100)) + "..."
    }
}
