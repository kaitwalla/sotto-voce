import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            Text("Profiles")
                .tabItem {
                    Label("Profiles", systemImage: "list.bullet")
                }

            Text("Settings")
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

#Preview {
    ContentView()
}
