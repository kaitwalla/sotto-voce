import XCTest
@testable import SottoVoce

final class TextFormatterTests: XCTestCase {
    var formatter: TextFormatter!
    var profile: TranscriptionProfile!

    override func setUp() {
        super.setUp()
        // Create a default profile for testing
        profile = TranscriptionProfile(
            id: UUID(),
            name: "Test Profile",
            capitalization: .sentences,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [],
            textReplacements: []
        )
        formatter = TextFormatter(profile: profile)
    }

    override func tearDown() {
        formatter = nil
        profile = nil
        super.tearDown()
    }

    // MARK: - Initialization Tests

    func testInitialization() {
        XCTAssertNotNil(formatter)
    }

    // MARK: - Capitalization Tests

    func testSentenceCapitalization() {
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Sentence Cap",
            capitalization: .sentences,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [],
            textReplacements: []
        )
        let formatter = TextFormatter(profile: profile)

        let input = "hello world. this is a test. how are you?"
        let expected = "Hello world. This is a test. How are you?"
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should capitalize first letter of sentences")
    }

    func testAllLowercaseCapitalization() {
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Lowercase",
            capitalization: .lowercase,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [],
            textReplacements: []
        )
        let formatter = TextFormatter(profile: profile)

        let input = "Hello World. THIS IS A TEST."
        let expected = "hello world. this is a test."
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should convert all to lowercase")
    }

    func testAllUppercaseCapitalization() {
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Uppercase",
            capitalization: .uppercase,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [],
            textReplacements: []
        )
        let formatter = TextFormatter(profile: profile)

        let input = "hello world. this is a test."
        let expected = "HELLO WORLD. THIS IS A TEST."
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should convert all to uppercase")
    }

    func testTitleCaseCapitalization() {
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Title Case",
            capitalization: .titleCase,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [],
            textReplacements: []
        )
        let formatter = TextFormatter(profile: profile)

        let input = "hello world and test"
        let expected = "Hello World And Test"
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should capitalize each word")
    }

    func testNoChangeCapitalization() {
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "No Change",
            capitalization: .none,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [],
            textReplacements: []
        )
        let formatter = TextFormatter(profile: profile)

        let input = "Hello WoRLd. tHiS Is A TeSt."
        let expected = "Hello WoRLd. tHiS Is A TeSt."
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should not change capitalization")
    }

    // MARK: - Custom Dictionary Tests

    func testCustomDictionaryReplacement() {
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Custom Dict",
            capitalization: .none,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: ["iphone": "iPhone", "xcode": "Xcode"],
            textReplacements: []
        )
        let formatter = TextFormatter(profile: profile)

        let input = "I love iphone and xcode"
        let expected = "I love iPhone and Xcode"
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should apply custom dictionary replacements")
    }

    func testCustomDictionaryCaseSensitive() {
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Case Sensitive Dict",
            capitalization: .none,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: ["ios": "iOS", "IOS": "iOS"],
            textReplacements: []
        )
        let formatter = TextFormatter(profile: profile)

        let input = "ios and IOS are the same"
        let expected = "iOS and iOS are the same"
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should handle case-sensitive dictionary entries")
    }

    // MARK: - Text Replacement Tests

    func testSimpleTextReplacement() {
        let replacements = [
            TextReplacement(id: UUID(), pattern: "dont", replacement: "don't", isRegex: false, isEnabled: true),
            TextReplacement(id: UUID(), pattern: "cant", replacement: "can't", isRegex: false, isEnabled: true)
        ]
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Replacements",
            capitalization: .none,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [:],
            textReplacements: replacements
        )
        let formatter = TextFormatter(profile: profile)

        let input = "I dont know if I cant do it"
        let expected = "I don't know if I can't do it"
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should apply simple text replacements")
    }

    func testRegexTextReplacement() {
        let replacements = [
            TextReplacement(id: UUID(), pattern: "\\b(\\d+)\\s*dollars?\\b", replacement: "$$$1", isRegex: true, isEnabled: true)
        ]
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Regex Replace",
            capitalization: .none,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [:],
            textReplacements: replacements
        )
        let formatter = TextFormatter(profile: profile)

        let input = "It costs 50 dollars"
        let expected = "It costs $50"
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should apply regex replacements")
    }

    func testDisabledReplacementIsIgnored() {
        let replacements = [
            TextReplacement(id: UUID(), pattern: "test", replacement: "TEST", isRegex: false, isEnabled: false)
        ]
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Disabled Replace",
            capitalization: .none,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [:],
            textReplacements: replacements
        )
        let formatter = TextFormatter(profile: profile)

        let input = "this is a test"
        let expected = "this is a test"
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Disabled replacements should be ignored")
    }

    // MARK: - Code Formatting Tests

    func testCodeFormattingInlineCode() {
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Code Format",
            capitalization: .none,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: true,
            customDictionary: [:],
            textReplacements: []
        )
        let formatter = TextFormatter(profile: profile)

        let input = "Use the function printf to print"
        let result = formatter.formatSync(input)

        // Code formatting should detect code-like words
        XCTAssertTrue(result.contains("printf"), "Should preserve code words")
    }

    // MARK: - Line Break Handling Tests

    func testLineBreakPreserve() {
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Preserve Breaks",
            capitalization: .none,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: [:],
            textReplacements: []
        )
        let formatter = TextFormatter(profile: profile)

        let input = "Line one\nLine two\nLine three"
        let expected = "Line one\nLine two\nLine three"
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should preserve line breaks")
    }

    func testLineBreakRemove() {
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Remove Breaks",
            capitalization: .none,
            punctuationStyle: .standard,
            lineBreakHandling: .remove,
            enableCodeFormatting: false,
            customDictionary: [:],
            textReplacements: []
        )
        let formatter = TextFormatter(profile: profile)

        let input = "Line one\nLine two\nLine three"
        let expected = "Line one Line two Line three"
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should remove line breaks")
    }

    // MARK: - Combined Formatting Tests

    func testCombinedFormatting() {
        let replacements = [
            TextReplacement(id: UUID(), pattern: "dont", replacement: "don't", isRegex: false, isEnabled: true)
        ]
        let profile = TranscriptionProfile(
            id: UUID(),
            name: "Combined",
            capitalization: .sentences,
            punctuationStyle: .standard,
            lineBreakHandling: .preserve,
            enableCodeFormatting: false,
            customDictionary: ["iphone": "iPhone"],
            textReplacements: replacements
        )
        let formatter = TextFormatter(profile: profile)

        let input = "i dont have an iphone. do you?"
        let expected = "I don't have an iPhone. Do you?"
        let result = formatter.formatSync(input)

        XCTAssertEqual(result, expected, "Should apply all formatting rules")
    }
}
