import SwiftUI

struct TextReplacementsView: View {
    @Binding var replacements: [TextReplacement]
    @State private var showingAddSheet: Bool = false

    var body: some View {
        List {
            // Replacements list
            if replacements.isEmpty {
                Section {
                    emptyStateView
                }
                .listRowBackground(Color.clear)
            } else {
                Section {
                    ForEach(replacements) { replacement in
                        ReplacementRowView(replacement: replacement)
                            .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                Button(role: .destructive) {
                                    deleteReplacement(replacement)
                                } label: {
                                    Label("Delete", systemImage: "trash")
                                }
                            }
                    }
                    .onDelete(perform: deleteReplacements)
                } header: {
                    HStack {
                        Text("Replacements (\(replacements.count))")
                        Spacer()
                        Button("Clear All") {
                            replacements.removeAll()
                        }
                        .font(.caption)
                        .foregroundColor(.red)
                    }
                }
            }

            // Tips section
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    tipRow(icon: "checkmark.circle", text: "Use literal mode for simple replacements")
                    tipRow(icon: "checkmark.circle", text: "Enable regex for pattern matching")
                    tipRow(icon: "checkmark.circle", text: "Examples: btw → by the way, \\d+ → NUMBER")
                }
                .font(.caption)
                .foregroundColor(.secondary)
            } header: {
                Text("Tips")
            }

            // Common replacements section
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    exampleRow(pattern: "btw", replacement: "by the way")
                    exampleRow(pattern: "thx", replacement: "thanks")
                    exampleRow(pattern: "pls", replacement: "please")
                    exampleRow(pattern: "asap", replacement: "as soon as possible")
                }
                .font(.caption)
            } header: {
                Text("Common Examples")
            }
        }
        .navigationTitle("Text Replacements")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingAddSheet = true }) {
                    Image(systemName: "plus")
                }
            }
        }
        .sheet(isPresented: $showingAddSheet) {
            AddReplacementSheet(replacements: $replacements, isPresented: $showingAddSheet)
        }
    }

    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: "arrow.left.arrow.right")
                .font(.system(size: 40))
                .foregroundColor(.secondary)
            Text("No Text Replacements")
                .font(.headline)
            Text("Add patterns to automatically replace text as you type")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            Button(action: { showingAddSheet = true }) {
                Label("Add Replacement", systemImage: "plus.circle.fill")
                    .font(.headline)
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 40)
    }

    private func deleteReplacement(_ replacement: TextReplacement) {
        replacements.removeAll(where: { $0.id == replacement.id })
    }

    private func deleteReplacements(at offsets: IndexSet) {
        replacements.remove(atOffsets: offsets)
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

    private func exampleRow(pattern: String, replacement: String) -> some View {
        HStack {
            Text("\"\(pattern)\"")
                .foregroundColor(.secondary)
            Image(systemName: "arrow.right")
                .font(.caption2)
                .foregroundColor(.secondary)
            Text("\"\(replacement)\"")
                .foregroundColor(.secondary)
        }
    }
}

// MARK: - Replacement Row View

struct ReplacementRowView: View {
    let replacement: TextReplacement

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(replacement.pattern)
                    .font(.body)
                    .foregroundColor(.primary)

                Image(systemName: "arrow.right")
                    .font(.caption)
                    .foregroundColor(.secondary)

                Text(replacement.replacement)
                    .font(.body)
                    .foregroundColor(.primary)

                Spacer()

                if replacement.isRegex {
                    Text("REGEX")
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.accentColor.opacity(0.2))
                        .foregroundColor(.accentColor)
                        .cornerRadius(4)
                }
            }

            if !replacement.isValid {
                Label("Invalid pattern", systemImage: "exclamationmark.triangle")
                    .font(.caption)
                    .foregroundColor(.red)
            }
        }
    }
}

// MARK: - Add Replacement Sheet

struct AddReplacementSheet: View {
    @Binding var replacements: [TextReplacement]
    @Binding var isPresented: Bool

    @State private var pattern: String = ""
    @State private var replacementText: String = ""
    @State private var isRegex: Bool = false
    @State private var showingError: Bool = false
    @State private var errorMessage: String = ""
    @State private var hideErrorWorkItem: DispatchWorkItem?

    @FocusState private var focusedField: Field?

    enum Field {
        case pattern, replacement
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Pattern", text: $pattern)
                        .textInputAutocapitalization(.never)
                        .disableAutocorrection(true)
                        .focused($focusedField, equals: .pattern)

                    TextField("Replacement", text: $replacementText)
                        .focused($focusedField, equals: .replacement)
                } header: {
                    Text("Replacement Rule")
                } footer: {
                    if showingError {
                        Text(errorMessage)
                            .foregroundColor(.red)
                    } else {
                        Text("Enter the text pattern to match and what to replace it with")
                    }
                }

                Section {
                    Toggle("Use Regular Expression", isOn: $isRegex)
                } footer: {
                    if isRegex {
                        Text("Pattern will be treated as a regular expression. Make sure your pattern is valid.")
                    } else {
                        Text("Pattern will be matched literally")
                    }
                }

                // Preview section
                if !pattern.isEmpty {
                    Section {
                        HStack {
                            Text(pattern)
                                .foregroundColor(.secondary)
                            Image(systemName: "arrow.right")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            Text(replacementText.isEmpty ? "(empty)" : replacementText)
                                .foregroundColor(replacementText.isEmpty ? .secondary : .primary)
                        }

                        if isRegex {
                            if let validationError = validateRegex(pattern) {
                                Label(validationError, systemImage: "exclamationmark.triangle")
                                    .font(.caption)
                                    .foregroundColor(.red)
                            } else {
                                Label("Valid regex pattern", systemImage: "checkmark.circle")
                                    .font(.caption)
                                    .foregroundColor(.green)
                            }
                        }
                    } header: {
                        Text("Preview")
                    }
                }
            }
            .navigationTitle("Add Replacement")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        isPresented = false
                    }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Add") {
                        addReplacement()
                    }
                    .disabled(!isValid)
                }
            }
            .onAppear {
                focusedField = .pattern
            }
        }
    }

    private var isValid: Bool {
        let trimmedPattern = pattern.trimmingCharacters(in: .whitespaces)
        guard !trimmedPattern.isEmpty else { return false }

        if isRegex {
            return validateRegex(trimmedPattern) == nil
        }

        return true
    }

    private func validateRegex(_ pattern: String) -> String? {
        do {
            _ = try NSRegularExpression(pattern: pattern, options: [])
            return nil
        } catch {
            return "Invalid regex: \(error.localizedDescription)"
        }
    }

    private func addReplacement() {
        let trimmedPattern = pattern.trimmingCharacters(in: .whitespaces)

        guard !trimmedPattern.isEmpty else {
            showError("Pattern cannot be empty")
            return
        }

        let newReplacement = TextReplacement(
            pattern: trimmedPattern,
            replacement: replacementText,
            isRegex: isRegex
        )

        guard newReplacement.isValid else {
            showError("Invalid replacement rule")
            return
        }

        replacements.append(newReplacement)
        isPresented = false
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
}

// MARK: - Preview

#Preview {
    NavigationView {
        TextReplacementsView(replacements: .constant([
            TextReplacement(pattern: "btw", replacement: "by the way"),
            TextReplacement(pattern: "thx", replacement: "thanks"),
            TextReplacement(pattern: "\\d+", replacement: "NUMBER", isRegex: true)
        ]))
    }
}

#Preview("Empty State") {
    NavigationView {
        TextReplacementsView(replacements: .constant([]))
    }
}
