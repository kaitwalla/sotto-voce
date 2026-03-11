import XCTest
@testable import SottoVoce

@available(iOS 26.0, macOS 15.0, *)
final class AITextProcessorTests: XCTestCase {

    // MARK: - Availability Tests

    func testAvailability() {
        // On iOS 26+, Foundation Models should be available
        XCTAssertTrue(AITextProcessor.isAvailable, "AITextProcessor should be available on iOS 26+")
    }

    // MARK: - Basic Processing Tests

    func testBasicTextProcessing() async throws {
        let processor = AITextProcessor()

        let input = "hello world this is a test"
        let prompt = "Capitalize the first letter of each sentence."

        do {
            let result = try await processor.processText(input, withPrompt: prompt)

            // The result should be modified in some way
            XCTAssertFalse(result.isEmpty, "Result should not be empty")

            // Note: We can't test exact output since Foundation Models behavior may vary
            // We just verify that processing completes without error
        } catch {
            XCTFail("Text processing should not throw error: \(error)")
        }
    }

    func testProcessingWithComplexPrompt() async throws {
        let processor = AITextProcessor()

        let input = "first item second item third item"
        let prompt = "Format as a bullet list. Each item should be on a new line with a bullet point."

        do {
            let result = try await processor.processText(input, withPrompt: prompt)

            // Verify we got a non-empty result
            XCTAssertFalse(result.isEmpty, "Result should not be empty")

            // The output should likely contain newlines or bullets
            // but we can't guarantee exact format
        } catch {
            XCTFail("Complex text processing should not throw error: \(error)")
        }
    }

    // MARK: - Session Management Tests

    func testSessionReset() async throws {
        let processor = AITextProcessor()

        // Process some text
        let input = "test input"
        let prompt = "Make this uppercase"

        _ = try await processor.processText(input, withPrompt: prompt)

        // Reset session
        await processor.resetSession()

        // Should still be able to process after reset
        do {
            _ = try await processor.processText(input, withPrompt: prompt)
        } catch {
            XCTFail("Processing after session reset should not throw error: \(error)")
        }
    }

    // MARK: - Integration Tests with TextFormatter

    func testTextFormatterWithAIProcessing() async throws {
        // Create a profile with a custom prompt
        let profile = TranscriptionProfile(
            name: "AI Test Profile",
            capitalizationStyle: .sentences,
            punctuationStyle: .standard,
            lineBreakStyle: .preserve,
            codeFormatting: false,
            customWords: [],
            textReplacements: [],
            prompt: "Make the text professional and well-formatted."
        )

        let formatter = TextFormatter(profile: profile)

        let input = "this is some raw transcribed text that needs formatting"

        // Use async format which should use AI
        let result = await formatter.format(input)

        // Verify we got a result
        XCTAssertFalse(result.isEmpty, "Formatted result should not be empty")

        // The result should be different from input (AI processed)
        // Note: We can't guarantee this since AI might return same text
        // but at minimum it shouldn't crash
    }

    func testTextFormatterFallbackWhenNoPrompt() async throws {
        // Create a profile WITHOUT a custom prompt
        let profile = TranscriptionProfile(
            name: "No Prompt Profile",
            capitalizationStyle: .sentences,
            punctuationStyle: .standard,
            lineBreakStyle: .preserve,
            codeFormatting: false,
            customWords: [],
            textReplacements: [],
            prompt: nil
        )

        let formatter = TextFormatter(profile: profile)

        let input = "hello world. this is a test."

        // Should use rule-based formatting
        let result = await formatter.format(input)

        // With sentence capitalization, should capitalize first letters
        XCTAssertTrue(result.hasPrefix("Hello"), "Should use rule-based formatting when no prompt")
    }

    func testSyncFormatterBypassesAI() {
        // Create a profile with a custom prompt
        let profile = TranscriptionProfile(
            name: "AI Test Profile",
            capitalizationStyle: .lowercase,
            punctuationStyle: .standard,
            lineBreakStyle: .preserve,
            codeFormatting: false,
            customWords: [],
            textReplacements: [],
            prompt: "Make this uppercase"
        )

        let formatter = TextFormatter(profile: profile)

        let input = "HELLO WORLD"

        // Use sync format which should NOT use AI
        let result = formatter.formatSync(input)

        // Should apply lowercase rule, not AI prompt
        XCTAssertEqual(result, "hello world", "Sync formatter should use rules, not AI")
    }
}
