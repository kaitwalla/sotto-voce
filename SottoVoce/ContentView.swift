import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            TestView()
                .tabItem {
                    Label("Test", systemImage: "keyboard")
                }

            Text("Profiles")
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
    }
}

struct TestView: View {
    @State private var text: String = ""
    @State private var multilineText: String = ""

    var body: some View {
        NavigationView {
            Form {
                Section {
                    TextField("Type here to test keyboard...", text: $text)
                } header: {
                    Text("Single Line Input")
                }

                Section {
                    TextEditor(text: $multilineText)
                        .frame(minHeight: 150)
                } header: {
                    Text("Multi-line Input")
                }

                Section {
                    Text(text.isEmpty ? "No input yet" : text)
                        .foregroundColor(.secondary)
                } header: {
                    Text("Single Line Preview")
                }

                Section {
                    Text(multilineText.isEmpty ? "No input yet" : multilineText)
                        .foregroundColor(.secondary)
                } header: {
                    Text("Multi-line Preview")
                }
            }
            .navigationTitle("Keyboard Test")
        }
    }
}

#Preview {
    ContentView()
}
