import SwiftUI

struct CustomDictionaryView: View {
    @Binding var words: [String]
    @State private var newWord: String = ""
    @State private var showingError: Bool = false
    @State private var errorMessage: String = ""
    @State private var hideErrorWorkItem: DispatchWorkItem?
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        List {
            // Add word section
            Section {
                HStack {
                    TextField("Add custom word", text: $newWord)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                        .focused($isTextFieldFocused)
                        .onSubmit {
                            addWord()
                        }

                    Button(action: addWord) {
                        Image(systemName: "plus.circle.fill")
                            .foregroundColor(.accentColor)
                    }
                    .disabled(newWord.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            } footer: {
                if showingError {
                    Text(errorMessage)
                        .foregroundColor(.red)
                }
            }

            // Words list section
            if words.isEmpty {
                Section {
                    VStack(spacing: 12) {
                        Image(systemName: "text.book.closed")
                            .font(.system(size: 40))
                            .foregroundColor(.secondary)
                        Text("No Custom Words")
                            .font(.headline)
                        Text("Add technical terms, names, or other words you frequently use")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 40)
                }
                .listRowBackground(Color.clear)
            } else {
                Section {
                    ForEach(sortedWords, id: \.self) { word in
                        HStack {
                            Text(word)
                            Spacer()
                            Button(action: {
                                deleteWord(word)
                            }) {
                                Image(systemName: "trash")
                                    .foregroundColor(.red)
                                    .font(.caption)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .onDelete(perform: deleteWords)
                } header: {
                    HStack {
                        Text("Words (\(words.count))")
                        Spacer()
                        Button("Clear All") {
                            words.removeAll()
                        }
                        .font(.caption)
                        .foregroundColor(.red)
                    }
                }
            }

            // Tips section
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    tipRow(icon: "checkmark.circle", text: "Custom words are case-sensitive")
                    tipRow(icon: "checkmark.circle", text: "Add abbreviations, acronyms, and technical terms")
                    tipRow(icon: "checkmark.circle", text: "Examples: API, SDK, SwiftUI, Xcode")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            } header: {
                Text("Tips")
            }
        }
        .navigationTitle("Custom Dictionary")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var sortedWords: [String] {
        words.sorted { $0.lowercased() < $1.lowercased() }
    }

    private func addWord() {
        let trimmed = newWord.trimmingCharacters(in: .whitespaces)

        guard !trimmed.isEmpty else {
            showError("Word cannot be empty")
            return
        }

        // Check for duplicates (case-sensitive)
        if words.contains(trimmed) {
            showError("Word already exists")
            return
        }

        words.append(trimmed)
        newWord = ""
        showingError = false
        isTextFieldFocused = true
    }

    private func deleteWord(_ word: String) {
        words.removeAll(where: { $0 == word })
    }

    private func deleteWords(at offsets: IndexSet) {
        let sorted = sortedWords
        for index in offsets {
            let word = sorted[index]
            words.removeAll(where: { $0 == word })
        }
    }

    private func showError(_ message: String) {
        errorMessage = message
        showingError = true

        // Cancel previous timer if it exists
        hideErrorWorkItem?.cancel()

        // Auto-hide error after 3 seconds
        let workItem = DispatchWorkItem { [weak hideErrorWorkItem] in
            showingError = false
            if hideErrorWorkItem != nil {
                self.hideErrorWorkItem = nil
            }
        }
        hideErrorWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + 3, execute: workItem)
    }

    private func tipRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .font(.caption2)
                .frame(width: 16)
            Text(text)
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationView {
        CustomDictionaryView(words: .constant(["Swift", "iOS", "Xcode", "SwiftUI"]))
    }
}

#Preview("Empty State") {
    NavigationView {
        CustomDictionaryView(words: .constant([]))
    }
}
