import Foundation

/// Represents different AI providers for cloud-based text post-processing
public enum AIProvider: String, Codable, CaseIterable, Identifiable {
    case appleOnDevice = "apple_on_device"
    case anthropic = "anthropic"
    case openai = "openai"
    case gemini = "gemini"
    case grok = "grok"

    public var id: String { rawValue }

    /// Display name for the provider
    public var displayName: String {
        switch self {
        case .appleOnDevice:
            return "Apple Intelligence (On-Device)"
        case .anthropic:
            return "Anthropic (Claude)"
        case .openai:
            return "OpenAI (GPT)"
        case .gemini:
            return "Google (Gemini)"
        case .grok:
            return "xAI (Grok)"
        }
    }

    /// Short description of the provider
    public var description: String {
        switch self {
        case .appleOnDevice:
            return "Private, offline processing using Apple's on-device intelligence (iOS 26+)"
        case .anthropic:
            return "Claude models - excellent for writing and complex reasoning"
        case .openai:
            return "GPT models - versatile and widely used"
        case .gemini:
            return "Gemini models - Google's latest AI technology"
        case .grok:
            return "Grok models - xAI's conversational AI"
        }
    }

    /// Whether this provider requires an API key
    public var requiresAPIKey: Bool {
        switch self {
        case .appleOnDevice:
            return false
        case .anthropic, .openai, .gemini, .grok:
            return true
        }
    }

    /// Whether this provider is available on the current device/OS
    public var isAvailable: Bool {
        switch self {
        case .appleOnDevice:
            if #available(iOS 26.0, *) {
                return true
            }
            return false
        case .anthropic, .openai, .gemini, .grok:
            // Cloud providers are always available (network permitting)
            return true
        }
    }

    /// Icon name for SF Symbols
    public var iconName: String {
        switch self {
        case .appleOnDevice:
            return "apple.logo"
        case .anthropic, .openai, .gemini, .grok:
            return "cloud"
        }
    }

    /// Default model for the provider
    public var defaultModel: String {
        switch self {
        case .appleOnDevice:
            return "default"
        case .anthropic:
            return "claude-3-5-haiku-20241022"
        case .openai:
            return "gpt-4o-mini"
        case .gemini:
            return "gemini-1.5-flash"
        case .grok:
            return "grok-2-latest"
        }
    }
}

/// Configuration for AI provider settings in a transcription profile
public struct AIProviderConfig: Codable, Equatable {
    /// The selected AI provider
    public var provider: AIProvider

    /// The model to use (provider-specific)
    public var model: String

    /// Whether AI post-processing is enabled
    public var enabled: Bool

    public init(
        provider: AIProvider = .appleOnDevice,
        model: String? = nil,
        enabled: Bool = false
    ) {
        self.provider = provider
        self.model = model ?? provider.defaultModel
        self.enabled = enabled
    }

    /// Whether this config requires an API key to be set
    public var requiresAPIKey: Bool {
        provider.requiresAPIKey
    }
}
