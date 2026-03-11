import SwiftUI
import AVFoundation

enum MicrophonePermissionStatus {
    case undetermined
    case denied
    case granted
}

struct SettingsView: View {
    @AppStorage("dictationEnabled", store: UserDefaults(suiteName: SharedConstants.appGroupIdentifier))
    private var dictationEnabled = false

    @AppStorage("hapticFeedbackEnabled", store: UserDefaults(suiteName: SharedConstants.appGroupIdentifier))
    private var hapticFeedbackEnabled = true

    @AppStorage("transcriptionBackend", store: UserDefaults(suiteName: SharedConstants.appGroupIdentifier))
    private var transcriptionBackend = "apple" // "apple" or "parakeet"

    @AppStorage("parakeetModelVersion", store: UserDefaults(suiteName: SharedConstants.appGroupIdentifier))
    private var parakeetModelVersion = "v3" // "v2" (English only) or "v3" (30 languages)

    @AppStorage("colorTheme", store: UserDefaults(suiteName: SharedConstants.appGroupIdentifier))
    private var colorThemeRaw = "rainbow"

    @State private var showOnboarding = false
    @State private var microphonePermissionStatus: MicrophonePermissionStatus = .undetermined

    private var colorTheme: ColorTheme {
        get { ColorTheme(rawValue: colorThemeRaw) ?? .rainbow }
        set { colorThemeRaw = newValue.rawValue }
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    Toggle("Enable Dictation", isOn: $dictationEnabled)

                    // Transcription backend picker
                    Picker("Transcription Engine", selection: $transcriptionBackend) {
                        Text("Apple Speech").tag("apple")
                        Text("Parakeet (On-Device)").tag("parakeet")
                    }

                    // Parakeet model version picker (only show if Parakeet is selected)
                    if transcriptionBackend == "parakeet" {
                        Picker("Parakeet Model", selection: $parakeetModelVersion) {
                            Text("English Only (~400MB)").tag("v2")
                            Text("30 Languages (~600MB)").tag("v3")
                        }
                    }

                    // Microphone permission status
                    HStack {
                        Image(systemName: microphonePermissionIcon)
                            .foregroundColor(microphonePermissionColor)
                        Text("Microphone Access")
                        Spacer()
                        Text(microphonePermissionText)
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }

                    // Request button if not granted
                    if microphonePermissionStatus != .granted {
                        Button("Request Permission") {
                            requestMicrophonePermission()
                        }
                    }

                    // Show model download only if Parakeet is selected
                    if transcriptionBackend == "parakeet" {
                        NavigationLink(destination: ModelManagementView()) {
                            HStack {
                                Image(systemName: "arrow.down.circle")
                                Text("Download AI Model")
                            }
                        }
                    }

                    // Dynamic footer text based on selected backend
                    if transcriptionBackend == "apple" {
                        Text("Uses Apple's built-in speech recognition. Requires internet connection and data is sent to Apple servers.")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    } else {
                        let modelSize = parakeetModelVersion == "v2" ? "~400MB" : "~600MB"
                        let languages = parakeetModelVersion == "v2" ? "English only" : "30+ languages"
                        Text("Uses on-device AI model (Parakeet). Private and works offline. The \(parakeetModelVersion == "v2" ? "English-only" : "multilingual") model supports \(languages) and requires downloading \(modelSize).")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("Voice Input")
                }

                Section {
                    Toggle("Haptic Feedback", isOn: $hapticFeedbackEnabled)
                    Text("Vibrate when keys are pressed")
                        .font(.caption)
                        .foregroundColor(.secondary)

                    Picker("Color Theme", selection: Binding(
                        get: { colorTheme },
                        set: { colorThemeRaw = $0.rawValue }
                    )) {
                        ForEach(ColorTheme.allCases, id: \.self) { theme in
                            Text(theme.displayName).tag(theme)
                        }
                    }
                    Text("Changes the colors of the waveform animation and record button")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text("Keyboard")
                }

                Section {
                    Button {
                        showOnboarding = true
                    } label: {
                        HStack {
                            Image(systemName: "questionmark.circle")
                            Text("Show Setup Guide")
                        }
                    }
                } header: {
                    Text("Help")
                }

                Section {
                    HStack {
                        Text("Version")
                        Spacer()
                        Text(Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "Unknown")
                            .foregroundColor(.secondary)
                    }
                } header: {
                    Text("About")
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showOnboarding) {
                OnboardingView()
            }
            .onAppear {
                checkMicrophonePermission()
            }
        }
    }

    // MARK: - Microphone Permission Helpers

    private var microphonePermissionIcon: String {
        switch microphonePermissionStatus {
        case .granted:
            return "checkmark.circle.fill"
        case .denied:
            return "xmark.circle.fill"
        case .undetermined:
            return "questionmark.circle"
        @unknown default:
            return "questionmark.circle"
        }
    }

    private var microphonePermissionColor: Color {
        switch microphonePermissionStatus {
        case .granted:
            return .green
        case .denied:
            return .red
        case .undetermined:
            return .orange
        @unknown default:
            return .gray
        }
    }

    private var microphonePermissionText: String {
        switch microphonePermissionStatus {
        case .granted:
            return "Granted"
        case .denied:
            return "Denied"
        case .undetermined:
            return "Not Requested"
        @unknown default:
            return "Unknown"
        }
    }

    private func checkMicrophonePermission() {
        if #available(iOS 17.0, *) {
            switch AVAudioApplication.shared.recordPermission {
            case .undetermined:
                microphonePermissionStatus = .undetermined
            case .denied:
                microphonePermissionStatus = .denied
            case .granted:
                microphonePermissionStatus = .granted
            @unknown default:
                microphonePermissionStatus = .undetermined
            }
        } else {
            switch AVAudioSession.sharedInstance().recordPermission {
            case .undetermined:
                microphonePermissionStatus = .undetermined
            case .denied:
                microphonePermissionStatus = .denied
            case .granted:
                microphonePermissionStatus = .granted
            @unknown default:
                microphonePermissionStatus = .undetermined
            }
        }
    }

    private func requestMicrophonePermission() {
        if #available(iOS 17.0, *) {
            AVAudioApplication.requestRecordPermission { granted in
                DispatchQueue.main.async {
                    checkMicrophonePermission()
                }
            }
        } else {
            AVAudioSession.sharedInstance().requestRecordPermission { granted in
                DispatchQueue.main.async {
                    checkMicrophonePermission()
                }
            }
        }
    }
}

#Preview {
    SettingsView()
}
