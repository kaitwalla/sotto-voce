import SwiftUI

struct ModelManagementView: View {
    @StateObject private var viewModel = ModelManagementViewModel()
    @AppStorage("parakeetModelVersion", store: UserDefaults(suiteName: SharedConstants.appGroupIdentifier))
    private var parakeetModelVersion = "v3"

    var body: some View {
        List {
            // Model Status Section
            Section {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Parakeet ASR Model")
                            .font(.headline)
                        Text(viewModel.modelInfo?.version == .v3 ? "Version 3 (Multilingual)" : "Version 2 (English)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }

                    Spacer()

                    if viewModel.isDownloaded {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                            .font(.title2)
                    } else {
                        Image(systemName: "arrow.down.circle")
                            .foregroundColor(.orange)
                            .font(.title2)
                    }
                }

                if let info = viewModel.modelInfo {
                    HStack {
                        Text("Model Size")
                        Spacer()
                        if let sizeMB = info.sizeInMB {
                            Text(String(format: "~%.0f MB", sizeMB))
                                .foregroundColor(.secondary)
                        }
                    }

                    HStack {
                        Text("Languages")
                        Spacer()
                        Text("\(info.supportedLanguages.count)")
                            .foregroundColor(.secondary)
                    }
                }
            } header: {
                Text("Model Status")
            }

            // Actions Section
            Section {
                if viewModel.isDownloaded {
                    // Model is downloaded - show delete option
                    Button(role: .destructive, action: {
                        viewModel.deleteModel()
                    }) {
                        HStack {
                            Image(systemName: "trash")
                            Text("Delete Model")
                        }
                    }
                    .disabled(viewModel.isDownloading)

                } else {
                    // Model not downloaded - show download button
                    if viewModel.isDownloading {
                        HStack {
                            ProgressView()
                                .progressViewStyle(.circular)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(viewModel.downloadStatusText)
                                    .font(.headline)
                                Text("This may take 30-60 seconds")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.vertical, 4)

                        Button("Cancel") {
                            viewModel.cancelDownload()
                        }
                        .foregroundColor(.red)

                    } else {
                        Button(action: {
                            Task {
                                await viewModel.downloadModel()
                            }
                        }) {
                            HStack {
                                Image(systemName: "arrow.down.circle.fill")
                                Text("Download Model")
                            }
                        }
                    }
                }
            } header: {
                Text("Actions")
            } footer: {
                if !viewModel.isDownloaded {
                    Text("The ASR model is required for voice transcription. You can download it now or later from Settings.")
                } else {
                    Text("Deleting the model will free up \(String(format: "~%.0f MB", viewModel.modelInfo?.sizeInMB ?? 0)) of storage. You can re-download it anytime.")
                }
            }

            // Error Display
            if let error = viewModel.errorMessage {
                Section {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.red)
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }

            // Info Section
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    infoRow(icon: "brain", text: "On-device AI model for speech recognition")
                    infoRow(icon: "lock.shield", text: "100% private - no data sent to servers")
                    infoRow(icon: "bolt.fill", text: "Fast and accurate transcription")
                    let languageInfo = viewModel.modelInfo?.version == .v2 ? "English only" : "Supports 30+ languages"
                    infoRow(icon: "globe", text: languageInfo)
                }
                .font(.caption)
                .foregroundColor(.secondary)
            } header: {
                Text("About")
            }
        }
        .navigationTitle("Model Management")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            let version: ParakeetTranscriptionEngine.ParakeetVersion = parakeetModelVersion == "v2" ? .v2 : .v3
            await viewModel.loadModelInfo(version: version)
        }
        .onChange(of: parakeetModelVersion) { oldValue, newValue in
            Task {
                let version: ParakeetTranscriptionEngine.ParakeetVersion = newValue == "v2" ? .v2 : .v3
                await viewModel.loadModelInfo(version: version)
            }
        }
    }

    private func infoRow(icon: String, text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Image(systemName: icon)
                .foregroundColor(.accentColor)
                .font(.caption2)
                .frame(width: 16)
            Text(text)
        }
    }
}

// MARK: - ViewModel

@MainActor
class ModelManagementViewModel: ObservableObject {
    @Published var modelInfo: ParakeetTranscriptionEngine.ModelInfo?
    @Published var isDownloading: Bool = false
    @Published var downloadProgress: Double = 0.0
    @Published var errorMessage: String?
    @Published var downloadStatusText: String = "Downloading models..."

    private var engine: ParakeetTranscriptionEngine?
    private var downloadTask: Task<Void, Error>?

    var isDownloaded: Bool {
        modelInfo?.isDownloaded ?? false
    }

    func loadModelInfo(version: ParakeetTranscriptionEngine.ParakeetVersion = .v3) async {
        let engine = ParakeetTranscriptionEngine(version: version)
        self.engine = engine
        self.modelInfo = engine.getModelInfo()
    }

    func downloadModel() async {
        guard let engine = engine else { return }

        isDownloading = true
        downloadProgress = 0.0
        errorMessage = nil
        downloadStatusText = "Downloading models from HuggingFace..."

        do {
            let task = try await engine.downloadModel { [weak self] progress in
                Task { @MainActor in
                    self?.downloadProgress = progress
                    if progress >= 1.0 {
                        self?.downloadStatusText = "Compiling models..."
                    } else if progress > 0 {
                        self?.downloadStatusText = "Downloading files..."
                    }
                }
            }

            downloadTask = task

            // Wait for download to complete
            try await task.value

            downloadStatusText = "Loading models..."

            // Reload model info with the same version
            await loadModelInfo(version: engine.version)
            isDownloading = false
            downloadProgress = 1.0

        } catch {
            errorMessage = "Download failed: \(error.localizedDescription)"
            isDownloading = false
            downloadProgress = 0.0
            downloadStatusText = "Downloading models..."
        }
    }

    func cancelDownload() {
        downloadTask?.cancel()
        downloadTask = nil
        isDownloading = false
        downloadProgress = 0.0
    }

    func deleteModel() {
        guard let engine = engine else { return }

        do {
            try engine.deleteModel()
            modelInfo = engine.getModelInfo()
        } catch {
            errorMessage = "Failed to delete model: \(error.localizedDescription)"
        }
    }
}

// MARK: - Preview

#Preview {
    NavigationView {
        ModelManagementView()
    }
}
