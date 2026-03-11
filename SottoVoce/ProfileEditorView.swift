import SwiftUI

struct ProfileEditorView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: ProfileEditorViewModel

    init(profile: TranscriptionProfile, profileManager: ProfileManager = .shared) {
        _viewModel = StateObject(wrappedValue: ProfileEditorViewModel(profile: profile, profileManager: profileManager))
    }

    var body: some View {
        Form {
            // Basic Section
            Section {
                TextField("Profile Name", text: $viewModel.name)
                    .font(.headline)
            } header: {
                Text("Basic")
            } footer: {
                if !viewModel.isNameValid {
                    Text("Profile name cannot be empty")
                        .foregroundColor(.red)
                }
            }

            // AI Processing Section
            Section {
                Toggle("AI Post-Processing", isOn: $viewModel.aiEnabled)

                if viewModel.aiEnabled {
                    Picker("AI Provider", selection: $viewModel.aiProvider) {
                        ForEach(AIProvider.allCases) { provider in
                            HStack {
                                Image(systemName: provider.iconName)
                                Text(provider.displayName)
                            }
                            .tag(provider)
                        }
                    }

                    // Show API key warning if needed
                    if viewModel.aiProvider.requiresAPIKey && !viewModel.hasAPIKey {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("API key required")
                                .font(.caption)
                            Spacer()
                            NavigationLink("Configure", destination: APIKeyManagementView())
                                .font(.caption)
                        }
                        .foregroundColor(.orange)
                    }

                    // Show unavailable warning for on-device on iOS < 26
                    if viewModel.aiProvider == .appleOnDevice && !viewModel.aiProvider.isAvailable {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("Requires iOS 26 or later")
                                .font(.caption)
                        }
                        .foregroundColor(.orange)
                    }
                }
            } header: {
                HStack {
                    Text("AI Processing")
                    Image(systemName: "sparkles")
                        .foregroundColor(.purple)
                        .font(.caption)
                }
            } footer: {
                if viewModel.aiEnabled {
                    Text(viewModel.aiProvider.description + " Cloud providers will automatically fall back to on-device processing if unavailable.")
                } else {
                    Text("Enable AI-powered text post-processing to refine transcriptions with custom prompts.")
                }
            }

            // Prompt Section (only show if AI is enabled)
            if viewModel.aiEnabled {
                Section {
                    TextEditor(text: Binding(
                        get: { viewModel.prompt ?? "" },
                        set: { viewModel.prompt = $0.isEmpty ? nil : $0 }
                    ))
                    .frame(minHeight: 80)
                    .font(.body)
                } header: {
                    Text("Custom Prompt")
                } footer: {
                    Text("Provide instructions for how the AI should process your transcribed text (e.g., 'Format as bullet points', 'Fix grammar and punctuation', 'Make professional').")
                }
            }

            // Formatting Section
            Section {
                Picker("Capitalization", selection: $viewModel.capitalizationStyle) {
                    Text("None").tag(CapitalizationStyle.none)
                    Text("Sentences").tag(CapitalizationStyle.sentences)
                    Text("All Words").tag(CapitalizationStyle.allWords)
                    Text("lowercase").tag(CapitalizationStyle.lowercase)
                    Text("UPPERCASE").tag(CapitalizationStyle.uppercase)
                }

                Picker("Punctuation", selection: $viewModel.punctuationStyle) {
                    Text("None").tag(PunctuationStyle.none)
                    Text("Standard").tag(PunctuationStyle.standard)
                    Text("Minimal").tag(PunctuationStyle.minimal)
                }

                Picker("Line Breaks", selection: $viewModel.lineBreakStyle) {
                    Text("Preserve").tag(LineBreakStyle.preserve)
                    Text("Remove").tag(LineBreakStyle.remove)
                    Text("Paragraph").tag(LineBreakStyle.paragraph)
                }
            } header: {
                Text("Formatting")
            } footer: {
                Text("Control how transcribed text is formatted")
            }

            // Code Formatting Section
            Section {
                Toggle("Code Formatting", isOn: $viewModel.codeFormatting)
            } header: {
                Text("Code")
            } footer: {
                Text("Automatically detect and format code snippets with backticks")
            }

            // Custom Dictionary Section
            Section {
                NavigationLink(destination: CustomDictionaryView(words: $viewModel.customWords)) {
                    HStack {
                        Text("Custom Words")
                        Spacer()
                        Text("\(viewModel.customWords.count)")
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            } header: {
                Text("Custom Dictionary")
            } footer: {
                Text("Add words for better recognition (e.g., technical terms, names)")
            }

            // Text Replacements Section
            Section {
                NavigationLink(destination: TextReplacementsView(replacements: $viewModel.textReplacements)) {
                    HStack {
                        Text("Text Replacements")
                        Spacer()
                        Text("\(viewModel.textReplacements.count)")
                            .foregroundColor(.secondary)
                        Image(systemName: "chevron.right")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
            } header: {
                Text("Text Replacements")
            } footer: {
                Text("Automatically replace text patterns (e.g., \"btw\" → \"by the way\")")
            }

            // Preview Section
            Section {
                Text(viewModel.previewText)
                    .font(.body)
                    .foregroundColor(.primary)
            } header: {
                Text("Preview")
            } footer: {
                Text("Example of how your text will be formatted")
            }
        }
        .navigationTitle("Edit Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Save") {
                    viewModel.save()
                    dismiss()
                }
                .disabled(!viewModel.isValid)
            }
            ToolbarItem(placement: .navigationBarLeading) {
                Button("Cancel") {
                    dismiss()
                }
            }
        }
    }
}

// MARK: - ViewModel

@MainActor
class ProfileEditorViewModel: ObservableObject {
    @Published var name: String
    @Published var capitalizationStyle: CapitalizationStyle
    @Published var punctuationStyle: PunctuationStyle
    @Published var lineBreakStyle: LineBreakStyle
    @Published var codeFormatting: Bool
    @Published var customWords: [String]
    @Published var textReplacements: [TextReplacement]
    @Published var prompt: String?
    @Published var aiEnabled: Bool
    @Published var aiProvider: AIProvider

    private let profileID: UUID
    private let profileManager: ProfileManager
    private let keychainManager = KeychainManager.shared

    var hasAPIKey: Bool {
        keychainManager.hasAPIKey(for: aiProvider)
    }

    init(profile: TranscriptionProfile, profileManager: ProfileManager = .shared) {
        self.profileID = profile.id
        self.name = profile.name
        self.capitalizationStyle = profile.capitalizationStyle
        self.punctuationStyle = profile.punctuationStyle
        self.lineBreakStyle = profile.lineBreakStyle
        self.codeFormatting = profile.codeFormatting
        self.customWords = profile.customWords
        self.textReplacements = profile.textReplacements
        self.prompt = profile.prompt
        self.aiEnabled = profile.aiConfig.enabled
        self.aiProvider = profile.aiConfig.provider
        self.profileManager = profileManager
    }

    var isNameValid: Bool {
        !name.trimmingCharacters(in: .whitespaces).isEmpty
    }

    var isValid: Bool {
        isNameValid && textReplacements.allSatisfy { $0.isValid }
    }

    var previewText: String {
        var sample = "hello world this is a test of the transcription system with some code like func main"

        // Apply capitalization
        switch capitalizationStyle {
        case .none:
            break
        case .sentences:
            sample = sample.prefix(1).uppercased() + sample.dropFirst()
        case .allWords:
            sample = sample.capitalized
        case .lowercase:
            sample = sample.lowercased()
        case .uppercase:
            sample = sample.uppercased()
        }

        // Apply punctuation
        switch punctuationStyle {
        case .none:
            break
        case .standard:
            sample += "."
        case .minimal:
            sample += "."
        }

        // Apply code formatting
        if codeFormatting && sample.contains("func") {
            sample = sample.replacingOccurrences(of: "func main", with: "`func main()`")
        }

        return sample
    }

    func save() {
        let aiConfig = AIProviderConfig(
            provider: aiProvider,
            model: aiProvider.defaultModel,
            enabled: aiEnabled
        )

        let updatedProfile = TranscriptionProfile(
            id: profileID,
            name: name,
            capitalizationStyle: capitalizationStyle,
            punctuationStyle: punctuationStyle,
            lineBreakStyle: lineBreakStyle,
            codeFormatting: codeFormatting,
            customWords: customWords,
            textReplacements: textReplacements,
            prompt: prompt,
            aiConfig: aiConfig
        )

        profileManager.updateProfile(updatedProfile)
    }
}

// MARK: - Preview

#Preview {
    NavigationView {
        ProfileEditorView(profile: .default)
    }
}
