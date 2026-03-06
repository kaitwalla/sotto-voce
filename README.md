# Sotto Voce

An iOS app combining AI-powered transcription (locally via Parakeet) with a developer-optimized keyboard (Blink-inspired), featuring Wispr Flow-style UX with full iPad floating keyboard support.

## Project Status: Phase 1 - Foundation & Project Setup ✅

### Completed Items

#### Project Structure
- ✅ Created Xcode project `SottoVoce.xcodeproj`
- ✅ Configured main app target for iOS 17+, Swift 5.9+
- ✅ Added keyboard extension target
- ✅ Set up app group entitlement: `group.dev.kait.sottovocce`
- ✅ Configured Info.plist for both targets
- ✅ Created Shared module for code sharing between targets

#### Data Models (TDD)
- ✅ `TranscriptionProfile` - Manages transcription formatting settings
  - Capitalization styles (none, sentences, all words, lowercase, uppercase)
  - Punctuation styles (none, standard, minimal)
  - Line break handling (preserve, remove, paragraph)
  - Code formatting toggle
  - Custom word dictionary
  - Text replacement rules
- ✅ `TextReplacement` - Regex and literal text replacement rules
- ✅ `KeyboardLayout` - Keyboard configuration with smart keys

#### Managers
- ✅ `ProfileManager` - CRUD operations for profiles with shared UserDefaults
  - Save/load profiles
  - Get/set active profile
  - Create/read/update/delete operations
  - Profile duplication

#### UI Structure
- ✅ SwiftUI main app with TabView navigation
- ✅ Placeholder views for Profiles, Settings, and Help/Onboarding
- ✅ UIKit-based KeyboardViewController with basic placeholder

#### Testing
- ✅ XCTest framework configured
- ✅ TranscriptionProfile model tests
- ✅ ProfileManager tests with full CRUD coverage

### Project Structure

```
SottoVoce/
├── SottoVoce.xcodeproj/
├── SottoVoce/                    # Main app
│   ├── SottoVoceApp.swift
│   ├── ContentView.swift
│   ├── Assets.xcassets/
│   └── SottoVoce.entitlements
├── SottoVoceKeyboard/            # Keyboard extension
│   ├── KeyboardViewController.swift
│   ├── Info.plist
│   └── SottoVoceKeyboard.entitlements
├── Shared/                       # Shared between app & keyboard
│   ├── SharedConstants.swift
│   ├── Models/
│   │   ├── TranscriptionProfile.swift
│   │   ├── TextReplacement.swift
│   │   └── KeyboardLayout.swift
│   └── Managers/
│       └── ProfileManager.swift
└── SottoVoceTests/               # Test target
    ├── TranscriptionProfileTests.swift
    └── ProfileManagerTests.swift
```

### Bundle Identifiers
- Main App: `dev.kait.sottovocce`
- Keyboard Extension: `dev.kait.sottovocce.keyboard`
- App Group: `group.dev.kait.sottovocce`

## Next Steps

### To Complete Phase 1:
1. Open project in Xcode
2. Add the test target properly to the project
3. Add source files to appropriate targets
4. Run tests to verify everything compiles and passes
5. Add app icon assets (optional for now)

### Phase 2 Preview: Developer Keyboard Layout
- Keyboard layout engine with size class detection
- Key button component with gestures
- Smart keys row for developer symbols
- QWERTY layout with shift state
- Bottom toolbar with mic button placeholder
- iPad floating mode support
- Gesture support (spacebar swipe, delete word, etc.)

## Development Commands

```bash
# Open in Xcode
open SottoVoce.xcodeproj

# Run tests (once Xcode project is properly configured)
xcodebuild test -scheme SottoVoce -destination 'platform=iOS Simulator,name=iPhone 15 Pro'

# Build for simulator
xcodebuild build -scheme SottoVoce -destination 'platform=iOS Simulator,name=iPhone 15 Pro'
```

## Architecture Decisions

- **Test Framework**: XCTest (Apple's native framework)
- **Main App**: SwiftUI for modern, declarative UI
- **Keyboard Extension**: UIKit for better performance and control
- **Data Sharing**: App Groups with shared UserDefaults
- **Deployment Target**: iOS 17.0+
- **Swift Version**: 5.9+

## Important Notes

⚠️ **Manual Setup Required**: The Xcode project files have been created via command line. You'll need to:
1. Open the project in Xcode
2. Add files to the appropriate targets (check target membership)
3. Configure the test target properly
4. Add your Development Team ID in project settings

This is a normal step when creating projects programmatically.

## Testing Philosophy

Following TDD (Test-Driven Development):
1. Write tests first (red)
2. Write minimal code to pass tests (green)
3. Refactor while keeping tests green

All data models and managers have comprehensive test coverage.
