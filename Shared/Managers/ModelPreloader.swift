//
//  ModelPreloader.swift
//  SottoVoce
//
//  Preloads Parakeet models in the background to speed up first use
//

import Foundation
import AVFoundation

/// Singleton service that preloads transcription models in the background
class ModelPreloader {
    static let shared = ModelPreloader()

    private var preloadTask: Task<Void, Never>?
    @MainActor private var cachedEngine: ParakeetTranscriptionEngine?

    private init() {}

    /// Start preloading the model in the background
    /// This should be called as early as possible (app/keyboard launch)
    func startPreloading() {
        // Check if already preloading
        if preloadTask != nil {
            return
        }

        preloadTask = Task.detached(priority: .utility) { [weak self] in
            do {
                // Get user's preferred model version from settings
                let defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
                let backendPreference = defaults?.string(forKey: "transcriptionBackend") ?? "apple"
                let parakeetVersion = defaults?.string(forKey: "parakeetModelVersion") ?? "v3"

                // Only preload if user has Parakeet selected
                guard backendPreference == "parakeet" else {
                    return
                }

                let version: ParakeetTranscriptionEngine.ParakeetVersion = parakeetVersion == "v2" ? .v2 : .v3
                let engine = ParakeetTranscriptionEngine(version: version)

                // Check if model is downloaded first
                guard engine.isModelDownloaded() else {
                    return
                }

                // Load models from disk (this is the slow part)
                try await engine.loadModelsFromDisk()

                // Cache the engine with loaded models - must update on MainActor
                await MainActor.run { [weak self] in
                    self?.cachedEngine = engine
                }

            } catch {
                // Silently fail - engine will be created on-demand if needed
            }
        }
    }

    /// Get a preloaded engine if available, or create a new one
    /// - Returns: TranscriptionEngine instance (may or may not have models preloaded)
    @MainActor
    func getEngine(version: ParakeetTranscriptionEngine.ParakeetVersion) -> ParakeetTranscriptionEngine {
        if let cached = cachedEngine {
            // Clear the cache so it's only used once
            cachedEngine = nil
            return cached
        } else {
            return ParakeetTranscriptionEngine(version: version)
        }
    }

    /// Cancel any ongoing preload
    func cancelPreload() {
        preloadTask?.cancel()
        preloadTask = nil
    }

    /// Clear the cached engine
    @MainActor
    func clearCache() {
        cachedEngine = nil
    }
}
