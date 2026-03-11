import SwiftUI

struct APIKeyManagementView: View {
    @StateObject private var viewModel = APIKeyManagementViewModel()
    @State private var showingAddKey = false
    @State private var selectedProvider: AIProvider?

    var body: some View {
        List {
            Section {
                ForEach(AIProvider.allCases.filter { $0.requiresAPIKey }) { provider in
                    HStack {
                        Image(systemName: provider.iconName)
                            .foregroundColor(.blue)
                            .frame(width: 30)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(provider.displayName)
                                .font(.headline)
                            Text(provider.description)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }

                        Spacer()

                        if viewModel.hasKey(for: provider) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                        } else {
                            Image(systemName: "exclamationmark.circle")
                                .foregroundColor(.orange)
                        }

                        Button(viewModel.hasKey(for: provider) ? "Update" : "Add") {
                            selectedProvider = provider
                            showingAddKey = true
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        if viewModel.hasKey(for: provider) {
                            Button(role: .destructive) {
                                viewModel.deleteKey(for: provider)
                            } label: {
                                Label("Delete", systemImage: "trash")
                            }
                        }
                    }
                }
            } header: {
                Text("Cloud AI Providers")
            } footer: {
                Text("API keys are stored securely in your device's keychain and are never shared.")
            }

            Section {
                Link(destination: URL(string: "https://console.anthropic.com/")!) {
                    HStack {
                        Text("Get Anthropic API Key")
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                    }
                }

                Link(destination: URL(string: "https://platform.openai.com/api-keys")!) {
                    HStack {
                        Text("Get OpenAI API Key")
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                    }
                }

                Link(destination: URL(string: "https://aistudio.google.com/app/apikey")!) {
                    HStack {
                        Text("Get Gemini API Key")
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                    }
                }

                Link(destination: URL(string: "https://x.ai/")!) {
                    HStack {
                        Text("Get Grok API Key")
                        Spacer()
                        Image(systemName: "arrow.up.right")
                            .font(.caption)
                    }
                }
            } header: {
                Text("Get API Keys")
            }
        }
        .navigationTitle("API Keys")
        .sheet(isPresented: $showingAddKey) {
            if let provider = selectedProvider {
                APIKeyEntryView(provider: provider, viewModel: viewModel)
            }
        }
        .alert("Error", isPresented: $viewModel.showError) {
            Button("OK", role: .cancel) {}
        } message: {
            Text(viewModel.errorMessage ?? "An unknown error occurred")
        }
    }
}

// MARK: - API Key Entry View

struct APIKeyEntryView: View {
    let provider: AIProvider
    @ObservedObject var viewModel: APIKeyManagementViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var apiKey: String = ""
    @FocusState private var isTextFieldFocused: Bool

    var body: some View {
        NavigationView {
            Form {
                Section {
                    HStack {
                        Image(systemName: provider.iconName)
                            .foregroundColor(.blue)
                        Text(provider.displayName)
                            .font(.headline)
                    }

                    Text(provider.description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text("Provider")
                }

                Section {
                    SecureField("Enter API Key", text: $apiKey)
                        .textContentType(.password)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .focused($isTextFieldFocused)
                } header: {
                    Text("API Key")
                } footer: {
                    Text("Your API key will be stored securely in your device's keychain.")
                }

                Section {
                    Button("Test Connection") {
                        // TODO: Implement test connection
                    }
                    .disabled(apiKey.isEmpty)
                } footer: {
                    Text("Test your API key to ensure it's valid before saving.")
                }
            }
            .navigationTitle("Add API Key")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Cancel") {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Save") {
                        viewModel.saveKey(apiKey, for: provider)
                        dismiss()
                    }
                    .disabled(apiKey.isEmpty)
                }
            }
            .onAppear {
                isTextFieldFocused = true
            }
        }
    }
}

// MARK: - ViewModel

@MainActor
class APIKeyManagementViewModel: ObservableObject {
    @Published var showError = false
    @Published var errorMessage: String?

    private let keychainManager = KeychainManager.shared

    func hasKey(for provider: AIProvider) -> Bool {
        keychainManager.hasAPIKey(for: provider)
    }

    func saveKey(_ key: String, for provider: AIProvider) {
        do {
            try keychainManager.saveAPIKey(key, for: provider)
            objectWillChange.send()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }

    func deleteKey(for provider: AIProvider) {
        do {
            try keychainManager.deleteAPIKey(for: provider)
            objectWillChange.send()
        } catch {
            errorMessage = error.localizedDescription
            showError = true
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationView {
        APIKeyManagementView()
    }
}
