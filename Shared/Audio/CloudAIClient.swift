import Foundation

/// Protocol for cloud AI provider clients
public protocol CloudAIClient {
    /// Process text with a custom prompt
    /// - Parameters:
    ///   - text: The text to process
    ///   - prompt: The custom instruction/prompt
    ///   - model: The model to use
    /// - Returns: The processed text
    /// - Throws: CloudAIError if processing fails
    func processText(_ text: String, withPrompt prompt: String, model: String) async throws -> String
}

/// Anthropic (Claude) API client
public class AnthropicClient: CloudAIClient {
    private let apiKey: String
    private let baseURL = "https://api.anthropic.com/v1/messages"

    public init(apiKey: String) {
        self.apiKey = apiKey
    }

    public func processText(_ text: String, withPrompt prompt: String, model: String) async throws -> String {
        var request = URLRequest(url: URL(string: baseURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(apiKey, forHTTPHeaderField: "x-api-key")
        request.setValue("2023-06-01", forHTTPHeaderField: "anthropic-version")

        let body: [String: Any] = [
            "model": model,
            "max_tokens": 4096,
            "messages": [
                [
                    "role": "user",
                    "content": """
                    \(prompt)

                    Text to process:
                    \(text)

                    Return only the processed text without any additional commentary or explanation.
                    """
                ]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw CloudAIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw CloudAIError.httpError(httpResponse.statusCode)
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let content = json["content"] as? [[String: Any]],
              let firstContent = content.first,
              let textContent = firstContent["text"] as? String else {
            throw CloudAIError.invalidResponseFormat
        }

        return textContent.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// OpenAI (GPT) API client
public class OpenAIClient: CloudAIClient {
    private let apiKey: String
    private let baseURL = "https://api.openai.com/v1/chat/completions"

    public init(apiKey: String) {
        self.apiKey = apiKey
    }

    public func processText(_ text: String, withPrompt prompt: String, model: String) async throws -> String {
        var request = URLRequest(url: URL(string: baseURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": model,
            "messages": [
                [
                    "role": "user",
                    "content": """
                    \(prompt)

                    Text to process:
                    \(text)

                    Return only the processed text without any additional commentary or explanation.
                    """
                ]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw CloudAIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw CloudAIError.httpError(httpResponse.statusCode)
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw CloudAIError.invalidResponseFormat
        }

        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// Google (Gemini) API client
public class GeminiClient: CloudAIClient {
    private let apiKey: String
    private let baseURL = "https://generativelanguage.googleapis.com/v1beta/models"

    public init(apiKey: String) {
        self.apiKey = apiKey
    }

    public func processText(_ text: String, withPrompt prompt: String, model: String) async throws -> String {
        let url = "\(baseURL)/\(model):generateContent?key=\(apiKey)"
        var request = URLRequest(url: URL(string: url)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")

        let body: [String: Any] = [
            "contents": [
                [
                    "parts": [
                        [
                            "text": """
                            \(prompt)

                            Text to process:
                            \(text)

                            Return only the processed text without any additional commentary or explanation.
                            """
                        ]
                    ]
                ]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw CloudAIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw CloudAIError.httpError(httpResponse.statusCode)
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let candidates = json["candidates"] as? [[String: Any]],
              let firstCandidate = candidates.first,
              let content = firstCandidate["content"] as? [String: Any],
              let parts = content["parts"] as? [[String: Any]],
              let firstPart = parts.first,
              let textContent = firstPart["text"] as? String else {
            throw CloudAIError.invalidResponseFormat
        }

        return textContent.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

/// xAI (Grok) API client
public class GrokClient: CloudAIClient {
    private let apiKey: String
    private let baseURL = "https://api.x.ai/v1/chat/completions"

    public init(apiKey: String) {
        self.apiKey = apiKey
    }

    public func processText(_ text: String, withPrompt prompt: String, model: String) async throws -> String {
        var request = URLRequest(url: URL(string: baseURL)!)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")

        let body: [String: Any] = [
            "model": model,
            "messages": [
                [
                    "role": "user",
                    "content": """
                    \(prompt)

                    Text to process:
                    \(text)

                    Return only the processed text without any additional commentary or explanation.
                    """
                ]
            ]
        ]

        request.httpBody = try JSONSerialization.data(withJSONObject: body)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw CloudAIError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            throw CloudAIError.httpError(httpResponse.statusCode)
        }

        guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let choices = json["choices"] as? [[String: Any]],
              let firstChoice = choices.first,
              let message = firstChoice["message"] as? [String: Any],
              let content = message["content"] as? String else {
            throw CloudAIError.invalidResponseFormat
        }

        return content.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}

// MARK: - Error Types

public enum CloudAIError: LocalizedError {
    case invalidResponse
    case httpError(Int)
    case invalidResponseFormat
    case networkUnavailable
    case apiKeyMissing

    public var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Received invalid response from AI provider"
        case .httpError(let code):
            return "AI provider returned error code: \(code)"
        case .invalidResponseFormat:
            return "Could not parse response from AI provider"
        case .networkUnavailable:
            return "Network connection unavailable"
        case .apiKeyMissing:
            return "API key not configured for this provider"
        }
    }
}
