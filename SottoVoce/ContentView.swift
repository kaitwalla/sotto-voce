import SwiftUI

struct ContentView: View {
    @AppStorage("hasCompletedOnboarding", store: UserDefaults(suiteName: SharedConstants.appGroupIdentifier))
    private var hasCompletedOnboarding = false

    @State private var showOnboarding = false

    var body: some View {
        TabView {
            TestView()
                .tabItem {
                    Label("Test", systemImage: "keyboard")
                }

            ProfileListView()
                .tabItem {
                    Label("Profiles", systemImage: "list.bullet")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }

            Text("Help")
                .tabItem {
                    Label("Help", systemImage: "questionmark.circle")
                }
        }
        .sheet(isPresented: $showOnboarding) {
            OnboardingView()
        }
        .onAppear {
            // Show onboarding on first launch
            if !hasCompletedOnboarding {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                    showOnboarding = true
                }
            }
        }
    }
}

struct TestView: View {
    @State private var text: String = ""
    @State private var multilineText: String = ""
    @FocusState private var focusedField: Field?

    enum Field {
        case singleLine
        case multiLine
    }

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Type here to test keyboard...", text: $text)
                        .focused($focusedField, equals: .singleLine)
                } header: {
                    Text("Single Line Input")
                }

                Section {
                    TextEditor(text: $multilineText)
                        .frame(minHeight: 150)
                        .focused($focusedField, equals: .multiLine)
                } header: {
                    Text("Multi-line Input")
                }

                Section {
                    Text(text.isEmpty ? "No input yet" : text)
                        .foregroundColor(.secondary)
                        .onTapGesture {
                            // Tapping on preview dismisses keyboard
                            focusedField = nil
                        }
                } header: {
                    Text("Single Line Preview")
                }

                Section {
                    Text(multilineText.isEmpty ? "No input yet" : multilineText)
                        .foregroundColor(.secondary)
                        .onTapGesture {
                            // Tapping on preview dismisses keyboard
                            focusedField = nil
                        }
                } header: {
                    Text("Multi-line Preview")
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .simultaneousGesture(
                // Tap gesture that allows tapping outside fields to dismiss
                TapGesture().onEnded { _ in
                    focusedField = nil
                }
            )
            .navigationTitle("Keyboard Test")
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") {
                        focusedField = nil
                    }
                }
            }
        }
    }
}

#Preview {
    ContentView()
}
