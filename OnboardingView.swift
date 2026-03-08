import SwiftUI

struct OnboardingView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("hasCompletedOnboarding", store: UserDefaults(suiteName: SharedConstants.appGroupIdentifier))
    private var hasCompletedOnboarding = false

    @State private var currentPage = 0

    private let pages = [
        OnboardingPage(
            title: "Welcome to SottoVoce",
            icon: "mic.fill",
            description: "A developer-focused keyboard with AI-powered voice transcription",
            details: "Type with precision using our Blink-inspired layout, or dictate naturally with on-device AI.",
            showContinueButton: true
        ),
        OnboardingPage(
            title: "Enable the Keyboard",
            icon: "keyboard",
            description: "Add SottoVoce to your keyboards",
            details: """
            1. Open iOS Settings
            2. Go to General → Keyboard → Keyboards
            3. Tap "Add New Keyboard"
            4. Select "SottoVoce"
            """,
            showContinueButton: true
        ),
        OnboardingPage(
            title: "Enable Full Access",
            icon: "lock.open",
            description: "Required for voice transcription",
            details: """
            1. In Settings → Keyboards → SottoVoce
            2. Toggle "Allow Full Access" ON

            Why? iOS requires this permission for keyboard extensions to:
            • Access the microphone
            • Process audio locally

            Your privacy: All transcription happens on-device. No data is sent to servers.
            """,
            showContinueButton: true
        ),
        OnboardingPage(
            title: "Download AI Model",
            icon: "arrow.down.circle",
            description: "Get the Parakeet speech recognition model",
            details: """
            To use voice transcription, you'll need to download the AI model (~600 MB).

            You can do this now or later from the Settings tab.
            """,
            showContinueButton: true
        ),
        OnboardingPage(
            title: "You're All Set!",
            icon: "checkmark.circle.fill",
            description: "Ready to start typing and dictating",
            details: """
            Tips:
            • Use the smart keys row for developer symbols
            • Swipe left/right on spacebar to move cursor
            • Long-press keys for alternate characters
            • Tap the mic button to start voice transcription

            Need help? Check the Help tab anytime.
            """,
            showContinueButton: false
        )
    ]

    var body: some View {
        VStack(spacing: 0) {
            // Page indicator
            HStack(spacing: 8) {
                ForEach(0..<pages.count, id: \.self) { index in
                    Circle()
                        .fill(currentPage == index ? Color.accentColor : Color.gray.opacity(0.3))
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.top, 20)

            // Content
            TabView(selection: $currentPage) {
                ForEach(0..<pages.count, id: \.self) { index in
                    OnboardingPageView(page: pages[index])
                        .tag(index)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))

            // Navigation buttons
            HStack {
                if currentPage > 0 {
                    Button("Back") {
                        withAnimation {
                            currentPage -= 1
                        }
                    }
                    .buttonStyle(.bordered)
                }

                Spacer()

                if pages[currentPage].showContinueButton {
                    Button("Continue") {
                        withAnimation {
                            if currentPage < pages.count - 1 {
                                currentPage += 1
                            }
                        }
                    }
                    .buttonStyle(.borderedProminent)
                } else {
                    Button("Get Started") {
                        hasCompletedOnboarding = true
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                }
            }
            .padding()
        }
        .interactiveDismissDisabled()
    }
}

struct OnboardingPage {
    let title: String
    let icon: String
    let description: String
    let details: String
    let showContinueButton: Bool
}

struct OnboardingPageView: View {
    let page: OnboardingPage

    var body: some View {
        ScrollView {
            VStack(spacing: 24) {
                Spacer()
                    .frame(height: 40)

                // Icon
                Image(systemName: page.icon)
                    .font(.system(size: 80))
                    .foregroundColor(.accentColor)

                // Title
                Text(page.title)
                    .font(.largeTitle)
                    .bold()
                    .multilineTextAlignment(.center)

                // Description
                Text(page.description)
                    .font(.title3)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)

                // Details
                Text(page.details)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.leading)
                    .padding(.horizontal, 32)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer()
            }
            .padding()
        }
    }
}

#Preview {
    OnboardingView()
}
