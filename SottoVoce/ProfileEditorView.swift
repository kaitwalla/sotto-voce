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

            // Prompt Section
            Section {
                TextEditor(text: Binding(
                    get: { viewModel.prompt ?? "" },
                    set: { viewModel.prompt = $0.isEmpty ? nil : $0 }
                ))
                .frame(minHeight: 80)
                .font(.body)
            } header: {
                Text("Prompt (Optional)")
            } footer: {
                Text("Add custom instructions or context for transcription formatting")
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

    private let profileID: UUID
    private let profileManager: ProfileManager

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
        let updatedProfile = TranscriptionProfile(
            id: profileID,
            name: name,
            capitalizationStyle: capitalizationStyle,
            punctuationStyle: punctuationStyle,
            lineBreakStyle: lineBreakStyle,
            codeFormatting: codeFormatting,
            customWords: customWords,
            textReplacements: textReplacements,
            prompt: prompt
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
