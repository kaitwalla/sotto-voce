import SwiftUI

struct SettingsView: View {
    @AppStorage("dictationEnabled", store: UserDefaults(suiteName: SharedConstants.appGroupIdentifier))
    private var dictationEnabled = false

    @AppStorage("hapticFeedbackEnabled", store: UserDefaults(suiteName: SharedConstants.appGroupIdentifier))
    private var hapticFeedbackEnabled = true

    var body: some View {
        NavigationView {
            Form {
                Section {
                    Toggle("Enable Dictation", isOn: $dictationEnabled)
                    Text("Show the microphone button in the keyboard toolbar. Disable this if you don't plan to use AI transcription (saves downloading the Parakeet model).")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text("Voice Input")
                }

                Section {
                    Toggle("Haptic Feedback", isOn: $hapticFeedbackEnabled)
                    Text("Vibrate when keys are pressed")
                        .font(.caption)
                        .foregroundColor(.secondary)
                } header: {
                    Text("Keyboard")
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
        }
    }
}

#Preview {
    SettingsView()
}
