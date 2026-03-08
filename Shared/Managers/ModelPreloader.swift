//
//  ModelPreloader.swift
//  SottoVoce
//
//  Preloads Parakeet models in the background to speed up first use
//

import Foundation
import AVFoundation

/// Singleton service that preloads transcription models in the background
@MainActor
class ModelPreloader {
    static let shared = ModelPreloader()

    private var preloadTask: Task<Void, Never>?
    private var cachedEngine: ParakeetTranscriptionEngine?

    private init() {}

    /// Start preloading the model in the background
    /// This should be called as early as possible (app/keyboard launch)
    func startPreloading() {
        // Check if already preloading or preloaded
        if preloadTask != nil || cachedEngine != nil {
            NSLog("🚀 Model already preloading or preloaded")
            return
        }

        NSLog("🚀 Starting background model preload...")

        preloadTask = Task.detached(priority: .utility) {
            do {
                // Get user's preferred model version from settings
                let defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
                let backendPreference = defaults?.string(forKey: "transcriptionBackend") ?? "apple"
                let parakeetVersion = defaults?.string(forKey: "parakeetModelVersion") ?? "v3"

                // Only preload if user has Parakeet selected
                guard backendPreference == "parakeet" else {
                    NSLog("🚀 User has Apple Speech selected, skipping Parakeet preload")
                    return
                }

                let version: ParakeetTranscriptionEngine.ParakeetVersion = parakeetVersion == "v2" ? .v2 : .v3
                let engine = ParakeetTranscriptionEngine(version: version)

                // Check if model is downloaded first
                guard engine.isModelDownloaded() else {
                    NSLog("🚀 Model not downloaded yet, skipping preload")
                    return
                }

                NSLog("🚀 Loading models into memory...")
                let startTime = Date()

                // Load models from disk (this is the slow part)
                try await engine.loadModelsFromDisk()

                let loadTime = Date().timeIntervalSince(startTime)
                NSLog("🚀 ✅ Models preloaded successfully in \(String(format: "%.2f", loadTime))s")

                // Cache the engine with loaded models
                self.cachedEngine = engine

            } catch {
                NSLog("🚀 ❌ Model preload failed: \(error.localizedDescription)")
            }
        }
    }

    /// Get a preloaded engine if available, or create a new one
    /// - Returns: TranscriptionEngine instance (may or may not have models preloaded)
    func getEngine(version: ParakeetTranscriptionEngine.ParakeetVersion) -> ParakeetTranscriptionEngine {
        if let cached = cachedEngine {
            NSLog("🚀 ✅ Returning preloaded engine")
            // Clear the cache so it's only used once
            cachedEngine = nil
            return cached
        } else {
            NSLog("🚀 ⚠️  No preloaded engine available, creating new one")
            return ParakeetTranscriptionEngine(version: version)
        }
    }

    /// Cancel any ongoing preload
    func cancelPreload() {
        preloadTask?.cancel()
        preloadTask = nil
    }

    /// Clear the cached engine
    func clearCache() {
        cachedEngine = nil
    }
}
