import Foundation
import FoundationModels

/// Handles AI-based text processing using Apple's Foundation Models framework
/// Available on iOS 26+, macOS 15+, iPadOS 26+, visionOS 2+
@available(iOS 26.0, macOS 15.0, *)
public actor AITextProcessor {

    // MARK: - Properties

    private var session: LanguageModelSession

    // MARK: - Initialization

    public init() {
        // Create a session with the default system language model
        self.session = LanguageModelSession()
     }

    // MARK: - Public Methods

    /// Check if Foundation Models is available on this device
    public static var isAvailable: Bool {
        if #available(iOS 26.0, macOS 15.0, *) {
            return true
        }
        return false
    }

    /// Process text with a custom prompt using Foundation Models
    /// - Parameters:
    ///   - text: The raw text to process
    ///   - prompt: The custom instruction/prompt for processing
    /// - Returns: The processed text
    /// - Throws: AITextProcessorError if processing fails
    public func processText(_ text: String, withPrompt prompt: String) async throws -> String {
        // Construct the full prompt
        let fullPrompt = """
        \(prompt)

        Text to process:
        \(text)

        Return only the processed text without any additional commentary or explanation.
        """

        // Get response from the model
        do {
            let response = try await session.respond(to: fullPrompt)

            // Extract the content from the Response
            // response.content is a String when using the basic respond(to:) API
            let cleanedResponse = cleanResponse(response.content)

            return cleanedResponse
        } catch {
            throw AITextProcessorError.processingFailed(error.localizedDescription)
        }
    }

    /// Process text with streaming for real-time feedback
    /// - Parameters:
    ///   - text: The raw text to process
    ///   - prompt: The custom instruction/prompt for processing
    ///   - onPartial: Callback for partial results
    /// - Returns: The final processed text
    /// - Throws: AITextProcessorError if processing fails
    public func streamProcessText(
        _ text: String,
        withPrompt prompt: String,
        onPartial: @escaping (String) -> Void
    ) async throws -> String {
        // Construct the full prompt
        let fullPrompt = """
        \(prompt)

        Text to process:
        \(text)

        Return only the processed text without any additional commentary or explanation.
        """

        var accumulatedText = ""

        // Stream response from the model
        do {
            let stream = session.streamResponse(to: fullPrompt)

            for try await snapshot in stream {
                // snapshot.content contains the accumulated text so far
                accumulatedText = snapshot.content
                onPartial(accumulatedText)
            }

            // Clean up the final response
            let cleanedResponse = cleanResponse(accumulatedText)

            return cleanedResponse
        } catch {
            throw AITextProcessorError.processingFailed(error.localizedDescription)
        }
    }

    /// Reset the session (useful for clearing context)
    public func resetSession() {
        // Create a new session to clear the transcript
        session = LanguageModelSession()
    }

    // MARK: - Private Methods

    /// Clean up the model's response
    /// Removes common artifacts like markdown code blocks, extra whitespace, etc.
    private func cleanResponse(_ response: String) -> String {
        var cleaned = response

        // Remove markdown code blocks if present
        if cleaned.hasPrefix("```") {
            // Remove opening ```
            if let firstNewline = cleaned.firstIndex(of: "\n") {
                cleaned = String(cleaned[cleaned.index(after: firstNewline)...])
            }

            // Remove closing ```
            if cleaned.hasSuffix("```") {
                cleaned = String(cleaned.dropLast(3))
            }
        }

        // Trim whitespace
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)

        return cleaned
    }
}

// MARK: - Error Types

public enum AITextProcessorError: LocalizedError {
    case sessionCreationFailed
    case processingFailed(String)
    case notAvailable

    public var errorDescription: String? {
        switch self {
        case .sessionCreationFailed:
            return "Failed to create language model session"
        case .processingFailed(let reason):
            return "Text processing failed: \(reason)"
        case .notAvailable:
            return "Foundation Models framework is not available on this device"
        }
    }
}
