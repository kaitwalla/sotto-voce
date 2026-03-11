//
//  HistoryManager.swift
//  SottoVoce
//
//  Manages transcription history with CRUD operations
//

import Foundation

/// Manages transcription history storage and retrieval
class HistoryManager {
    static let shared = HistoryManager()

    private let defaults: UserDefaults?
    private let historyKey = "transcriptionHistory"
    private let maxHistoryEntries = 500 // Limit history to prevent unbounded growth

    // In-memory cache for performance
    private var cachedHistory: [TranscriptionHistoryEntry] = []
    private let queue = DispatchQueue(label: "com.sottovocce.historymanager", attributes: .concurrent)

    private init() {
        self.defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
        loadHistory()
    }

    // MARK: - Loading

    /// Load history from UserDefaults
    private func loadHistory() {
        queue.async(flags: .barrier) {
            guard let defaults = self.defaults,
                  let data = defaults.data(forKey: self.historyKey) else {
                self.cachedHistory = []
                return
            }

            do {
                let decoder = JSONDecoder()
                self.cachedHistory = try decoder.decode([TranscriptionHistoryEntry].self, from: data)
            } catch {
                self.cachedHistory = []
            }
        }
    }

    // MARK: - Saving

    /// Save history to UserDefaults
    private func saveHistory() {
        queue.async(flags: .barrier) {
            do {
                let encoder = JSONEncoder()
                let data = try encoder.encode(self.cachedHistory)
                self.defaults?.set(data, forKey: self.historyKey)
            } catch {
                // Silently fail - history is not critical
            }
        }
    }

    // MARK: - CRUD Operations

    /// Add a new entry to history
    /// - Parameter entry: The transcription entry to add
    func addEntry(_ entry: TranscriptionHistoryEntry) {
        queue.async(flags: .barrier) {
            // Add to beginning (most recent first)
            self.cachedHistory.insert(entry, at: 0)

            // Trim to max size
            if self.cachedHistory.count > self.maxHistoryEntries {
                self.cachedHistory = Array(self.cachedHistory.prefix(self.maxHistoryEntries))
            }

            self.saveHistory()
        }
    }

    /// Get all history entries
    /// - Parameter completion: Called with array of entries (most recent first)
    func getAllEntries(completion: @escaping ([TranscriptionHistoryEntry]) -> Void) {
        queue.async {
            completion(self.cachedHistory)
        }
    }

    /// Get all history entries synchronously (for SwiftUI)
    /// - Returns: Array of entries (most recent first)
    func getAllEntries() -> [TranscriptionHistoryEntry] {
        queue.sync {
            return cachedHistory
        }
    }

    /// Get a specific entry by ID
    /// - Parameter id: The entry ID
    /// - Returns: The entry if found
    func getEntry(by id: UUID) -> TranscriptionHistoryEntry? {
        queue.sync {
            return cachedHistory.first { $0.id == id }
        }
    }

    /// Delete an entry by ID
    /// - Parameter id: The entry ID to delete
    func deleteEntry(by id: UUID) {
        queue.async(flags: .barrier) {
            self.cachedHistory.removeAll { $0.id == id }
            self.saveHistory()
        }
    }

    /// Delete multiple entries
    /// - Parameter ids: Set of entry IDs to delete
    func deleteEntries(ids: Set<UUID>) {
        queue.async(flags: .barrier) {
            self.cachedHistory.removeAll { ids.contains($0.id) }
            self.saveHistory()
        }
    }

    /// Clear all history
    func clearAll() {
        queue.async(flags: .barrier) {
            self.cachedHistory = []
            self.saveHistory()
        }
    }

    // MARK: - Filtering & Search

    /// Search history by text content
    /// - Parameter query: Search query
    /// - Returns: Matching entries
    func search(query: String) -> [TranscriptionHistoryEntry] {
        guard !query.isEmpty else {
            return getAllEntries()
        }

        return queue.sync {
            return cachedHistory.filter { entry in
                entry.text.localizedCaseInsensitiveContains(query)
            }
        }
    }

    /// Get entries from a specific date range
    /// - Parameters:
    ///   - start: Start date
    ///   - end: End date
    /// - Returns: Entries within the date range
    func getEntries(from start: Date, to end: Date) -> [TranscriptionHistoryEntry] {
        queue.sync {
            return cachedHistory.filter { entry in
                entry.timestamp >= start && entry.timestamp <= end
            }
        }
    }

    /// Get entries by profile
    /// - Parameter profileID: Profile UUID
    /// - Returns: Entries created with this profile
    func getEntries(forProfile profileID: UUID) -> [TranscriptionHistoryEntry] {
        queue.sync {
            return cachedHistory.filter { entry in
                entry.profileID == profileID
            }
        }
    }

    // MARK: - Statistics

    /// Get total number of entries
    var count: Int {
        queue.sync {
            return cachedHistory.count
        }
    }

    /// Get total words transcribed
    var totalWords: Int {
        queue.sync {
            return cachedHistory.reduce(0) { sum, entry in
                sum + entry.text.split(separator: " ").count
            }
        }
    }

    /// Get total recording time
    var totalDuration: TimeInterval {
        queue.sync {
            return cachedHistory.reduce(0.0) { sum, entry in
                sum + (entry.duration ?? 0.0)
            }
        }
    }
}
