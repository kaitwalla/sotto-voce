import SwiftUI

@main
struct SottoVoceApp: App {
    init() {
        // Start preloading models in the background as soon as app launches
        ModelPreloader.shared.startPreloading()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
