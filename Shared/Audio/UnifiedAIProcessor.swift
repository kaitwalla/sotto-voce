import Foundation
import FoundationModels

/// Unified AI processor that supports multiple providers with automatic fallback
public actor UnifiedAIProcessor {

    // MARK: - Properties

    private let keychainManager: KeychainManager
    private var onDeviceProcessor: AITextProcessor?

    // MARK: - Initialization

    public init(keychainManager: KeychainManager = .shared) {
        self.keychainManager = keychainManager

        // Initialize on-device processor if available
        if #available(iOS 26.0, macOS 15.0, *) {
            self.onDeviceProcessor = AITextProcessor()
        }
    }

    // MARK: - Public Methods

    /// Process text using the specified AI provider configuration
    /// - Parameters:
    ///   - text: The raw text to process
    ///   - prompt: The custom instruction/prompt for processing
    ///   - config: The AI provider configuration
    /// - Returns: The processed text
    /// - Throws: UnifiedAIProcessorError if processing fails
    public func processText(
        _ text: String,
        withPrompt prompt: String,
        config: AIProviderConfig
    ) async throws -> String {
        // If AI processing is disabled, return text as-is
        guard config.enabled else {
            return text
        }

        // Try the configured provider first
        do {
            return try await processWithProvider(
                text,
                prompt: prompt,
                provider: config.provider,
                model: config.model
            )
        } catch {
            // If cloud provider fails, try to fallback to on-device
            if config.provider != .appleOnDevice {
                print("Cloud AI failed (\(error.localizedDescription)), attempting fallback to on-device...")
                return try await fallbackToOnDevice(text, prompt: prompt)
            }
            throw error
        }
    }

    // MARK: - Private Methods

    /// Process text with a specific provider
    private func processWithProvider(
        _ text: String,
        prompt: String,
        provider: AIProvider,
        model: String
    ) async throws -> String {
        switch provider {
        case .appleOnDevice:
            return try await processWithOnDevice(text, prompt: prompt)

        case .anthropic:
            return try await processWithCloud(text, prompt: prompt, provider: .anthropic, model: model)

        case .openai:
            return try await processWithCloud(text, prompt: prompt, provider: .openai, model: model)

        case .gemini:
            return try await processWithCloud(text, prompt: prompt, provider: .gemini, model: model)

        case .grok:
            return try await processWithCloud(text, prompt: prompt, provider: .grok, model: model)
        }
    }

    /// Process with Apple's on-device Foundation Models
    private func processWithOnDevice(_ text: String, prompt: String) async throws -> String {
        guard #available(iOS 26.0, macOS 15.0, *) else {
            throw UnifiedAIProcessorError.onDeviceNotAvailable
        }

        guard let processor = onDeviceProcessor else {
            throw UnifiedAIProcessorError.onDeviceNotAvailable
        }

        return try await processor.processText(text, withPrompt: prompt)
    }

    /// Process with a cloud AI provider
    private func processWithCloud(
        _ text: String,
        prompt: String,
        provider: AIProvider,
        model: String
    ) async throws -> String {
        // Get API key from keychain
        guard let apiKey = try keychainManager.getAPIKey(for: provider) else {
            throw UnifiedAIProcessorError.apiKeyMissing(provider)
        }

        // Create client for the provider
        let client: CloudAIClient
        switch provider {
        case .anthropic:
            client = AnthropicClient(apiKey: apiKey)
        case .openai:
            client = OpenAIClient(apiKey: apiKey)
        case .gemini:
            client = GeminiClient(apiKey: apiKey)
        case .grok:
            client = GrokClient(apiKey: apiKey)
        case .appleOnDevice:
            throw UnifiedAIProcessorError.invalidProvider
        }

        // Make the API call
        return try await client.processText(text, withPrompt: prompt, model: model)
    }

    /// Fallback to on-device processing if available
    private func fallbackToOnDevice(_ text: String, prompt: String) async throws -> String {
        guard #available(iOS 26.0, macOS 15.0, *) else {
            throw UnifiedAIProcessorError.fallbackNotAvailable
        }

        guard let processor = onDeviceProcessor else {
            throw UnifiedAIProcessorError.fallbackNotAvailable
        }

        return try await processor.processText(text, withPrompt: prompt)
    }

    /// Reset the on-device session (useful for clearing context)
    public func resetOnDeviceSession() async {
        if #available(iOS 26.0, macOS 15.0, *) {
            await onDeviceProcessor?.resetSession()
        }
    }
}

// MARK: - Error Types

public enum UnifiedAIProcessorError: LocalizedError {
    case onDeviceNotAvailable
    case apiKeyMissing(AIProvider)
    case invalidProvider
    case fallbackNotAvailable
    case processingFailed(String)

    public var errorDescription: String? {
        switch self {
        case .onDeviceNotAvailable:
            return "On-device AI processing is not available on this device (requires iOS 26+)"
        case .apiKeyMissing(let provider):
            return "API key not configured for \(provider.displayName)"
        case .invalidProvider:
            return "Invalid AI provider configuration"
        case .fallbackNotAvailable:
            return "Cloud AI failed and on-device fallback is not available (requires iOS 26+)"
        case .processingFailed(let reason):
            return "AI processing failed: \(reason)"
        }
    }
}
