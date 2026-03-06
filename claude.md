# Sotto Voce Development Plan

## Project Overview

iOS app combining AI-powered transcription (locally via Parakeet) with a developer-optimized keyboard (Blink-inspired). Wispr Flow-style UX with full iPad floating keyboard support.

**No swipe typing** - focusing on precision, developer tools, and AI transcription quality.

---

## Core Principles

### Test-Driven Development
- **Write tests first** for all new functionality
- Tests should fail initially
- Write minimal code to make tests pass
- Refactor while keeping tests green

### Phase Workflow
Each phase follows this structure:

1. **Pre-work Replan**
   - Review what already exists in the codebase
   - Check for completed functionality from previous phases
   - Identify any architectural changes needed
   - Update task list if scope has changed
   - Ask user about any ambiguities or blockers

2. **Implementation**
   - Write tests first
   - Implement code to satisfy tests
   - Refactor for clarity and performance

3. **Post-work Wrapup**
   - Run full test suite
   - Check for any TODO comments or unfinished work
   - Document any technical debt
   - Ask user about discovered issues or decisions needed
   - Verify phase goals are 100% complete

---

## Phase 1: Foundation & Project Setup

### Pre-work Replan
- [ ] Review current directory structure
- [ ] Check if Xcode project already exists
- [ ] Verify iOS version requirements (iOS 17+ for latest features)
- [ ] Confirm team ID and bundle identifier conventions
- [ ] Ask about preferred testing framework (XCTest vs Quick/Nimble)

### Tasks

#### 1.1 Xcode Project Structure
- [ ] **Test**: Verify project compiles for iOS 17+
- [ ] Create Xcode project `SottoVoce.xcodeproj`
- [ ] Configure main app target (iOS 17+, Swift 5.9+)
- [ ] Add keyboard extension target
- [ ] Set up app group entitlement: `group.dev.kait.sottovocce`
- [ ] Configure Info.plist for both targets
- [ ] **Test**: Build both targets successfully

#### 1.2 Shared Framework Setup
- [ ] **Test**: Verify shared container is accessible from both targets
- [ ] Create Shared framework/module
- [ ] Configure target membership (Main App + Keyboard Extension)
- [ ] Set up App Group for shared UserDefaults
- [ ] Create constants file with app group identifier
- [ ] **Test**: Write and read data from shared container in both targets

#### 1.3 Data Models (TDD)
- [ ] **Test**: `TranscriptionProfile` encodes/decodes to JSON correctly
- [ ] **Test**: Default profile has expected values
- [ ] **Test**: Profile validation catches invalid data
- [ ] Implement `TranscriptionProfile` model
- [ ] Implement `KeyboardLayout` model
- [ ] Implement `TextReplacement` model
- [ ] Add Codable conformance with tests
- [ ] **Test**: All model tests pass

#### 1.4 Profile Manager (TDD)
- [ ] **Test**: `ProfileManager.saveProfiles()` persists to shared container
- [ ] **Test**: `ProfileManager.loadProfiles()` returns saved profiles
- [ ] **Test**: `ProfileManager.getActiveProfile()` returns default on first run
- [ ] **Test**: Profile CRUD operations work correctly
- [ ] Implement `ProfileManager` with shared UserDefaults
- [ ] Add create/read/update/delete methods
- [ ] Add default profile creation
- [ ] **Test**: All ProfileManager tests pass

#### 1.5 Basic Main App UI
- [ ] **Test**: App launches without crashing
- [ ] **Test**: Navigation structure exists
- [ ] Create SwiftUI app structure
- [ ] Add navigation container (TabView or NavigationStack)
- [ ] Create placeholder views: Profiles, Settings, Onboarding
- [ ] Add app icons and launch screen
- [ ] **Test**: UI tests verify all screens are reachable

#### 1.6 Basic Keyboard Extension
- [ ] **Test**: Keyboard extension loads without crashing
- [ ] **Test**: Keyboard responds to text input in test app
- [ ] Create `KeyboardViewController` (UIKit-based)
- [ ] Add basic UILabel placeholder
- [ ] Configure Info.plist for keyboard permissions
- [ ] Add RequestsOpenAccess = YES
- [ ] **Test**: Keyboard can be added in iOS Settings
- [ ] **Test**: Keyboard appears when selected in test app

### Post-work Wrapup
- [ ] Run all tests - confirm 100% pass rate
- [ ] Check for TODO/FIXME comments
- [ ] Verify both targets build and run
- [ ] Document any architectural decisions made
- [ ] Ask user: Any issues with project structure? Ready for Phase 2?

---

## Phase 2: Developer Keyboard Layout

### Pre-work Replan
- [ ] Review existing keyboard extension structure
- [ ] Check if UIKit vs SwiftUI was chosen (prefer UIKit for keyboard extensions)
- [ ] Verify constraint-based layout system is set up
- [ ] Ask about specific key layout preferences (custom symbols, positions)
- [ ] Confirm support for portrait and landscape on iPad

### Tasks

#### 2.1 Keyboard Layout Engine (TDD)
- [ ] **Test**: `KeyboardLayoutEngine` generates key positions for iPhone size
- [ ] **Test**: `KeyboardLayoutEngine` generates key positions for iPad docked
- [ ] **Test**: `KeyboardLayoutEngine` generates key positions for iPad floating
- [ ] **Test**: Layout adapts to trait collection changes
- [ ] Implement `KeyboardLayoutEngine` with size class detection
- [ ] Add key positioning calculations
- [ ] Support dynamic sizing based on container bounds
- [ ] **Test**: All layout engine tests pass

#### 2.2 Key Button Component (TDD)
- [ ] **Test**: Key button displays correct label
- [ ] **Test**: Key button triggers action on tap
- [ ] **Test**: Long press shows alternate characters
- [ ] **Test**: Haptic feedback fires on press
- [ ] Create `KeyButton` UIView subclass
- [ ] Add gesture recognizers (tap, long-press)
- [ ] Implement visual feedback (highlight on press)
- [ ] Add accessibility labels
- [ ] **Test**: All key button tests pass

#### 2.3 Smart Keys Row (TDD)
- [ ] **Test**: Smart row contains expected developer keys (Esc, Tab, {, }, etc.)
- [ ] **Test**: Smart row adapts width based on available space
- [ ] **Test**: Keys can be customized via settings
- [ ] Implement `SmartKeysRow` view
- [ ] Add configurable key list
- [ ] Implement scrolling for overflow keys
- [ ] Add long-press variants for symbols
- [ ] **Test**: All smart row tests pass

#### 2.4 QWERTY Layout (TDD)
- [ ] **Test**: Standard QWERTY keys are positioned correctly
- [ ] **Test**: Shift key toggles capitalization
- [ ] **Test**: Special character key switches to symbols layout
- [ ] **Test**: Return key adapts label based on text field type
- [ ] Implement main QWERTY key layout
- [ ] Add shift state management
- [ ] Create symbols/numbers alternate layout
- [ ] Implement layout switching
- [ ] **Test**: All QWERTY layout tests pass

#### 2.5 Bottom Toolbar (TDD)
- [ ] **Test**: Toolbar contains: 123 key, mic button, spacebar, globe key
- [ ] **Test**: Spacebar swipe moves cursor (test via UITextDocumentProxy)
- [ ] **Test**: Globe key is present (system handles switching)
- [ ] Create `BottomToolbar` view
- [ ] Implement spacebar with swipe gesture
- [ ] Add placeholder mic button (non-functional for now)
- [ ] Add number/symbol toggle key
- [ ] **Test**: All toolbar tests pass

#### 2.6 iPad Floating Mode Support (TDD)
- [ ] **Test**: Keyboard scales correctly in floating mode
- [ ] **Test**: Keyboard uses full width in docked mode
- [ ] **Test**: Layout remains usable in all orientations
- [ ] **Test**: Trait collection changes trigger re-layout
- [ ] Implement `traitCollectionDidChange` handler
- [ ] Add size class detection (.compact vs .regular)
- [ ] Create adaptive constraints for all modes
- [ ] Override `intrinsicContentSize` for floating mode
- [ ] **Test**: Manual testing on iPad in all three modes

#### 2.7 Gesture Support (TDD)
- [ ] **Test**: Spacebar left swipe moves cursor backward
- [ ] **Test**: Spacebar right swipe moves cursor forward
- [ ] **Test**: Delete key left swipe deletes word
- [ ] **Test**: Long press on keys shows variants
- [ ] Implement cursor movement via UITextDocumentProxy
- [ ] Add delete word gesture
- [ ] Add long-press gesture for character variants
- [ ] **Test**: All gesture tests pass

### Post-work Wrapup
- [ ] Run all tests - confirm 100% pass rate
- [ ] Test keyboard manually on physical iPad (all three modes)
- [ ] Check for TODO/FIXME comments
- [ ] Verify keyboard is fully functional for basic typing
- [ ] Document keyboard gesture patterns
- [ ] Ask user: Does keyboard layout meet expectations? Any key positions to adjust?

---

## Phase 3: Parakeet Integration

### Pre-work Replan
- [ ] Research latest FluidAudio version and API
- [ ] Check CoreML model sizes and download strategy
- [ ] Verify app group has sufficient storage for models
- [ ] Ask about language priorities (English first, then expand?)
- [ ] Confirm memory budget for keyboard extension (~60MB limit)

### Tasks

#### 3.1 FluidAudio Framework Setup
- [ ] **Test**: FluidAudio framework imports successfully
- [ ] Add FluidAudio via SPM or manual framework
- [ ] Link framework to both main app and keyboard extension
- [ ] Download Parakeet CoreML models (parakeet-tdt-0.6b-v3-coreml)
- [ ] Add models to app bundle or download on first launch
- [ ] **Test**: Models load without errors

#### 3.2 Audio Session Manager (TDD)
- [ ] **Test**: Audio session activates with correct category
- [ ] **Test**: Audio session persists across app suspension (main app)
- [ ] **Test**: Microphone permission is requested
- [ ] **Test**: Audio session is accessible from keyboard extension
- [ ] Implement `AudioSessionManager` in shared code
- [ ] Configure AVAudioSession for recording
- [ ] Add background audio capability
- [ ] Handle interruptions and route changes
- [ ] **Test**: All audio session tests pass

#### 3.3 Audio Input Handler (TDD)
- [ ] **Test**: Audio capture starts without errors
- [ ] **Test**: Audio buffers are captured at 16kHz (Parakeet requirement)
- [ ] **Test**: Audio capture stops cleanly
- [ ] **Test**: Memory usage stays within limits
- [ ] Implement `AudioInputHandler` with AVAudioEngine
- [ ] Configure audio format (16kHz, mono, 16-bit)
- [ ] Add circular buffer for audio data
- [ ] Implement start/stop recording
- [ ] **Test**: All audio input tests pass

#### 3.4 Transcription Engine (TDD)
- [ ] **Test**: `TranscriptionEngine.initialize()` loads model successfully
- [ ] **Test**: Short audio clip produces expected transcription
- [ ] **Test**: Real-time streaming produces partial results
- [ ] **Test**: Transcription completes and returns final text
- [ ] **Test**: Engine handles errors gracefully (no crash on bad audio)
- [ ] Implement `TranscriptionEngine` with FluidAudio/Parakeet
- [ ] Add model loading with error handling
- [ ] Implement streaming inference
- [ ] Add result callbacks (partial + final)
- [ ] Handle model memory management
- [ ] **Test**: All transcription engine tests pass

#### 3.5 Text Formatting (TDD)
- [ ] **Test**: Profile with auto-capitalization capitalizes sentences
- [ ] **Test**: Profile with code formatting adds backticks
- [ ] **Test**: Custom word dictionary applies corrections
- [ ] **Test**: Text replacements apply regex patterns
- [ ] Implement `TextFormatter` class
- [ ] Add capitalization rules
- [ ] Add punctuation handling
- [ ] Add code formatting (inline/block backticks)
- [ ] Apply custom dictionaries
- [ ] Apply text replacement rules
- [ ] **Test**: All formatting tests pass

#### 3.6 Performance Optimization
- [ ] **Test**: Transcription latency is <2s for 10s audio
- [ ] **Test**: Memory usage stays under 50MB in keyboard extension
- [ ] **Test**: No memory leaks over 100 transcription cycles
- [ ] Profile with Instruments (Time Profiler + Leaks)
- [ ] Optimize buffer sizes
- [ ] Implement model preloading strategy
- [ ] Add memory warning handlers
- [ ] **Test**: Performance tests pass benchmarks

### Post-work Wrapup
- [ ] Run all tests - confirm 100% pass rate
- [ ] Profile memory usage with Instruments
- [ ] Test transcription quality with various accents/speeds
- [ ] Check for TODO/FIXME comments
- [ ] Document Parakeet integration architecture
- [ ] Ask user: Transcription quality acceptable? Need additional languages?

---

## Phase 4: Transcription UI in Keyboard

### Pre-work Replan
- [ ] Review Wispr Flow UX pattern notes
- [ ] Check existing keyboard layout for mic button placement
- [ ] Verify transcription engine is fully functional
- [ ] Ask about recording UI preferences (waveform, timer, both?)
- [ ] Confirm profile switcher design (dropdown, segmented control, etc.)

### Tasks

#### 4.1 Mic Button Component (TDD)
- [ ] **Test**: Mic button shows idle state initially
- [ ] **Test**: Tap transitions to recording state
- [ ] **Test**: Recording state shows animated indicator
- [ ] **Test**: Second tap transitions to processing state
- [ ] **Test**: Processing completes and returns to idle
- [ ] Implement `MicButton` view with state machine
- [ ] Add state: idle, recording, processing, error
- [ ] Implement animations for each state
- [ ] Add haptic feedback on state changes
- [ ] **Test**: All mic button tests pass

#### 4.2 Recording Overlay (TDD)
- [ ] **Test**: Overlay appears when recording starts
- [ ] **Test**: Waveform visualizer reflects audio input
- [ ] **Test**: Timer shows elapsed recording time
- [ ] **Test**: Cancel button discards recording
- [ ] **Test**: Done button finalizes transcription
- [ ] Create `RecordingOverlay` view
- [ ] Implement real-time waveform visualization
- [ ] Add recording timer
- [ ] Add cancel and done buttons
- [ ] Handle user interactions
- [ ] **Test**: All overlay tests pass

#### 4.3 Session Management (TDD)
- [ ] **Test**: First tap opens main app if session inactive
- [ ] **Test**: App activates session and returns to keyboard
- [ ] **Test**: Keyboard detects active session and starts recording
- [ ] **Test**: Session persists across keyboard dismissals
- [ ] Implement session state tracking in shared container
- [ ] Add URL scheme for app-to-keyboard communication
- [ ] Implement session activation in main app
- [ ] Add session check in keyboard extension
- [ ] **Test**: All session management tests pass

#### 4.4 Transcription Flow (TDD)
- [ ] **Test**: Recording starts when mic button tapped
- [ ] **Test**: Partial results appear during recording
- [ ] **Test**: Final transcription inserts into text field
- [ ] **Test**: Formatting profile is applied to output
- [ ] **Test**: Errors show user-friendly messages
- [ ] Wire up mic button to `TranscriptionEngine`
- [ ] Display partial results in overlay
- [ ] Apply `TextFormatter` to final result
- [ ] Insert formatted text via UITextDocumentProxy
- [ ] Handle errors with retry option
- [ ] **Test**: End-to-end transcription flow works

#### 4.5 Profile Switcher (TDD)
- [ ] **Test**: Profile switcher displays available profiles
- [ ] **Test**: Current profile is highlighted
- [ ] **Test**: Tap switches active profile
- [ ] **Test**: Profile preference persists across sessions
- [ ] Create `ProfileSwitcher` UI component
- [ ] Load profiles from ProfileManager
- [ ] Display profile names and icons
- [ ] Implement selection handling
- [ ] Save active profile to shared container
- [ ] **Test**: All profile switcher tests pass

#### 4.6 Error Handling & Edge Cases (TDD)
- [ ] **Test**: No microphone permission shows alert
- [ ] **Test**: No active session prompts user to open app
- [ ] **Test**: Network unavailable doesn't break (already offline)
- [ ] **Test**: Low memory warning stops recording gracefully
- [ ] **Test**: Background interruption (phone call) pauses recording
- [ ] Add permission checks before recording
- [ ] Implement graceful degradation
- [ ] Add user-facing error messages
- [ ] Handle system interruptions
- [ ] **Test**: All edge case tests pass

### Post-work Wrapup
- [ ] Run all tests - confirm 100% pass rate
- [ ] Test full transcription flow on physical device
- [ ] Verify session management works after app restart
- [ ] Check for TODO/FIXME comments
- [ ] Document transcription UX flow
- [ ] Ask user: Is transcription UX intuitive? Any confusion points?

---

## Phase 5: Main App - Profile Management

### Pre-work Replan
- [ ] Review existing main app UI structure
- [ ] Check if SwiftUI navigation is set up correctly
- [ ] Verify ProfileManager is fully functional from Phase 1
- [ ] Ask about desired profile editor features (priorities)
- [ ] Confirm UI design preferences (standard iOS, custom styling)

### Tasks

#### 5.1 Profile List View (TDD)
- [ ] **Test**: Profile list displays all saved profiles
- [ ] **Test**: Default profile shows indicator badge
- [ ] **Test**: Swipe to delete removes profile
- [ ] **Test**: Tap profile navigates to editor
- [ ] **Test**: Reorder profiles via drag gesture
- [ ] Implement `ProfileListView` in SwiftUI
- [ ] Display profiles from ProfileManager
- [ ] Add swipe actions (delete, duplicate)
- [ ] Implement drag-to-reorder
- [ ] Add "+" button for new profile
- [ ] **Test**: All list view tests pass

#### 5.2 Profile Editor View (TDD)
- [ ] **Test**: Editor loads profile data correctly
- [ ] **Test**: Name field updates profile name
- [ ] **Test**: Formatting toggles update profile
- [ ] **Test**: Save button persists changes
- [ ] **Test**: Cancel discards changes
- [ ] Implement `ProfileEditorView` in SwiftUI
- [ ] Add form fields for all profile properties
- [ ] Create sections: Basic, Formatting, Code, Language
- [ ] Implement save/cancel logic
- [ ] Add validation (name required, etc.)
- [ ] **Test**: All editor tests pass

#### 5.3 Formatting Options (TDD)
- [ ] **Test**: Capitalization picker shows all options
- [ ] **Test**: Punctuation style updates profile
- [ ] **Test**: Line break style updates profile
- [ ] **Test**: Code formatting toggle works
- [ ] Add pickers for capitalization styles
- [ ] Add pickers for punctuation styles
- [ ] Add pickers for line break handling
- [ ] Add toggle for code formatting
- [ ] Preview formatted text in real-time
- [ ] **Test**: All formatting option tests pass

#### 5.4 Custom Dictionary (TDD)
- [ ] **Test**: Custom words list displays correctly
- [ ] **Test**: Add word button adds to list
- [ ] **Test**: Delete word removes from list
- [ ] **Test**: Words are case-sensitive
- [ ] Create `CustomDictionaryView`
- [ ] Add list of custom words
- [ ] Add text field + button to add words
- [ ] Implement delete functionality
- [ ] **Test**: All custom dictionary tests pass

#### 5.5 Text Replacements (TDD)
- [ ] **Test**: Replacement list displays pattern and replacement
- [ ] **Test**: Add replacement creates new entry
- [ ] **Test**: Regex toggle enables pattern matching
- [ ] **Test**: Invalid regex shows error
- [ ] Create `TextReplacementsView`
- [ ] Add list of replacements (pattern → replacement)
- [ ] Add form to create new replacement
- [ ] Implement regex validation
- [ ] Add toggle for regex vs literal
- [ ] **Test**: All text replacement tests pass

#### 5.6 Profile Duplication & Defaults (TDD)
- [ ] **Test**: Duplicate creates copy with "(Copy)" suffix
- [ ] **Test**: Set as default marks profile and unmarks others
- [ ] **Test**: Cannot delete default profile
- [ ] **Test**: Deleting non-default works correctly
- [ ] Implement profile duplication logic
- [ ] Add "Set as Default" action
- [ ] Prevent deletion of default profile
- [ ] **Test**: All duplication/default tests pass

### Post-work Wrapup
- [ ] Run all tests - confirm 100% pass rate
- [ ] Test profile CRUD operations manually
- [ ] Verify profile changes reflect in keyboard immediately
- [ ] Check for TODO/FIXME comments
- [ ] Document profile data structure
- [ ] Ask user: Profile editor intuitive? Missing any features?

---

## Phase 6: Settings & Onboarding

### Pre-work Replan
- [ ] Review what settings are needed based on previous phases
- [ ] Check if permissions are already requested elsewhere
- [ ] Ask about analytics/crash reporting preferences
- [ ] Confirm onboarding flow steps
- [ ] Verify keyboard tutorial content

### Tasks

#### 6.1 Settings View (TDD)
- [ ] **Test**: Settings view displays all options
- [ ] **Test**: Toggle settings persist across launches
- [ ] **Test**: Picker selections persist correctly
- [ ] Implement `SettingsView` in SwiftUI
- [ ] Add sections: Audio, Keyboard, Appearance, About
- [ ] Create setting rows with toggles/pickers
- [ ] Persist settings in UserDefaults (shared)
- [ ] **Test**: All settings tests pass

#### 6.2 Audio Settings (TDD)
- [ ] **Test**: Sample rate picker updates audio configuration
- [ ] **Test**: Model selection updates active Parakeet model
- [ ] **Test**: Changes take effect immediately
- [ ] Add sample rate picker (16kHz default)
- [ ] Add model selection (Parakeet v2 vs v3)
- [ ] Add audio quality explanations
- [ ] **Test**: Audio settings tests pass

#### 6.3 Keyboard Settings (TDD)
- [ ] **Test**: Haptic feedback toggle enables/disables haptics
- [ ] **Test**: Key sound toggle enables/disables sounds
- [ ] **Test**: Long press duration slider updates timing
- [ ] Add haptic feedback toggle
- [ ] Add key click sounds toggle
- [ ] Add long press duration slider
- [ ] Preview settings in real-time
- [ ] **Test**: Keyboard settings tests pass

#### 6.4 Permissions Management (TDD)
- [ ] **Test**: Microphone permission status displays correctly
- [ ] **Test**: Full Access status displays correctly
- [ ] **Test**: Tapping opens iOS Settings app
- [ ] Implement `PermissionsView`
- [ ] Check AVAudioSession.recordPermission status
- [ ] Display permission states with icons
- [ ] Add "Open Settings" buttons
- [ ] **Test**: Permission view tests pass

#### 6.5 Onboarding Flow (TDD)
- [ ] **Test**: Onboarding shows on first launch only
- [ ] **Test**: Each step displays correct content
- [ ] **Test**: "Next" advances to next step
- [ ] **Test**: "Skip" closes onboarding
- [ ] **Test**: Completing onboarding sets flag
- [ ] Implement `OnboardingView` with pager
- [ ] Create steps: Welcome, Enable Keyboard, Permissions, Session, Test
- [ ] Add illustrations/screenshots for each step
- [ ] Add skip and next buttons
- [ ] Persist completion flag
- [ ] **Test**: All onboarding tests pass

#### 6.6 Keyboard Tutorial (TDD)
- [ ] **Test**: Tutorial shows keyboard features
- [ ] **Test**: Interactive tutorial detects user actions
- [ ] **Test**: Completing tutorial dismisses view
- [ ] Create `KeyboardTutorialView`
- [ ] Show smart keys, gestures, mic button
- [ ] Add interactive callouts
- [ ] Guide user through first transcription
- [ ] **Test**: Tutorial tests pass

### Post-work Wrapup
- [ ] Run all tests - confirm 100% pass rate
- [ ] Walk through onboarding flow as new user
- [ ] Verify settings changes apply immediately
- [ ] Check for TODO/FIXME comments
- [ ] Document settings architecture
- [ ] Ask user: Onboarding clear? Any missing info?

---

## Phase 7: Polish & Testing

### Pre-work Replan
- [ ] Review all previous phases for completion
- [ ] Check test coverage percentage (aim for >80%)
- [ ] List known bugs from previous phases
- [ ] Ask about performance expectations (latency, memory)
- [ ] Confirm App Store submission timeline

### Tasks

#### 7.1 Comprehensive Testing
- [ ] **Test**: Full test suite passes (all phases)
- [ ] **Test**: UI tests cover critical user flows
- [ ] **Test**: Performance tests meet benchmarks
- [ ] Run all unit tests - achieve >80% coverage
- [ ] Run all UI tests on simulator
- [ ] Run integration tests on physical device
- [ ] Fix any failing tests
- [ ] **Test**: Zero test failures

#### 7.2 iPad Floating Mode Refinement
- [ ] **Test**: All three modes work perfectly (docked, undocked, floating)
- [ ] **Test**: Rotation works smoothly in all modes
- [ ] **Test**: Multitasking split screen doesn't break layout
- [ ] Test on iPad Mini, iPad Air, iPad Pro 12.9"
- [ ] Fix any layout issues
- [ ] Optimize touch targets for floating mode
- [ ] **Test**: Manual QA checklist complete

#### 7.3 Performance Optimization
- [ ] **Test**: Transcription latency <2s for 10s clips
- [ ] **Test**: Memory stays under 50MB in keyboard
- [ ] **Test**: App launch time <2s
- [ ] **Test**: No memory leaks over 1000 operations
- [ ] Profile with Instruments (CPU, Memory, Leaks)
- [ ] Optimize hot paths
- [ ] Reduce allocations in critical code
- [ ] Fix memory leaks
- [ ] **Test**: All performance benchmarks met

#### 7.4 Accessibility
- [ ] **Test**: VoiceOver reads all UI elements correctly
- [ ] **Test**: Dynamic Type scales text appropriately
- [ ] **Test**: High contrast mode works
- [ ] Add accessibility labels to all buttons
- [ ] Support Dynamic Type in keyboard
- [ ] Test with VoiceOver enabled
- [ ] Support reduced motion preferences
- [ ] **Test**: Accessibility audit passes

#### 7.5 Error Handling & Edge Cases
- [ ] **Test**: App handles all error scenarios gracefully
- [ ] **Test**: No crashes in error conditions
- [ ] **Test**: User-facing error messages are clear
- [ ] Review all error paths
- [ ] Add missing error handling
- [ ] Improve error messages
- [ ] Add retry mechanisms
- [ ] **Test**: Error scenario tests pass

#### 7.6 Visual Polish
- [ ] **Test**: Animations are smooth (60fps)
- [ ] **Test**: Dark mode works correctly
- [ ] **Test**: Colors follow iOS design guidelines
- [ ] Refine animations and transitions
- [ ] Implement dark mode support
- [ ] Add haptic feedback where appropriate
- [ ] Polish visual details (shadows, colors, spacing)
- [ ] **Test**: Visual QA checklist complete

#### 7.7 Documentation
- [ ] Write README with setup instructions
- [ ] Document architecture decisions
- [ ] Add inline code documentation
- [ ] Create developer onboarding guide
- [ ] Document known limitations
- [ ] Add troubleshooting section

### Post-work Wrapup
- [ ] Run final test suite - 100% pass rate
- [ ] Complete QA checklist on all devices
- [ ] No TODO/FIXME comments remain
- [ ] All documentation complete
- [ ] Performance benchmarks met
- [ ] Ask user: Ready for App Store submission? Any final changes?

---

## Phase 8: App Store Preparation

### Pre-work Replan
- [ ] Verify app is 100% functional
- [ ] Check App Store Connect account setup
- [ ] Review App Store guidelines for keyboards
- [ ] Ask about pricing strategy (free, paid, IAP)
- [ ] Confirm marketing copy and screenshots

### Tasks

#### 8.1 App Store Assets
- [ ] Create app icon (1024x1024)
- [ ] Design 6.5" iPhone screenshots (required)
- [ ] Design 12.9" iPad Pro screenshots (required)
- [ ] Record app preview video (optional)
- [ ] Write app description
- [ ] Write keywords for search optimization
- [ ] Create promotional text

#### 8.2 Privacy & Compliance
- [ ] Create privacy policy
- [ ] Add privacy manifest (PrivacyInfo.xcprivacy)
- [ ] Document data collection (none for on-device)
- [ ] Add required purpose strings to Info.plist
- [ ] Review GDPR compliance
- [ ] Review App Store Review Guidelines

#### 8.3 Build Preparation
- [ ] Update version number and build number
- [ ] Create release build configuration
- [ ] Enable bitcode (if applicable)
- [ ] Configure code signing
- [ ] Archive and validate build
- [ ] Test on multiple devices

#### 8.4 Submission
- [ ] Create app listing in App Store Connect
- [ ] Upload build via Xcode or Transporter
- [ ] Fill out app metadata
- [ ] Submit for review
- [ ] Monitor review status
- [ ] Respond to any reviewer questions

### Post-work Wrapup
- [ ] App submitted successfully
- [ ] All assets uploaded correctly
- [ ] Review notes document any concerns
- [ ] Ask user: Marketing plan ready? Launch date target?

---

## Testing Strategy Summary

### Unit Tests (TDD)
- Models (Codable, validation)
- Managers (ProfileManager, AudioSessionManager)
- Engines (TranscriptionEngine, TextFormatter)
- Layout calculations
- Business logic

### Integration Tests
- App-to-keyboard communication
- Audio pipeline (capture → transcription → formatting)
- Profile changes reflecting in keyboard
- Session management flow

### UI Tests
- Main app navigation
- Profile CRUD operations
- Settings persistence
- Onboarding flow
- Keyboard interaction

### Manual QA Checklist
- iPad floating mode (3 modes × 2 orientations)
- Multiple device sizes
- Dark mode
- Accessibility (VoiceOver, Dynamic Type)
- Low memory conditions
- Background interruptions
- Permissions edge cases

---

## Success Criteria

### Phase Completion
Each phase is complete when:
- ✅ All tests pass (100%)
- ✅ No TODO/FIXME comments remain
- ✅ Post-work wrapup checklist complete
- ✅ User approves and confirms ready for next phase

### App Release Ready
- ✅ All 8 phases complete
- ✅ Test coverage >80%
- ✅ Performance benchmarks met
- ✅ No known critical bugs
- ✅ App Store assets complete
- ✅ Successfully submitted to App Store

---

## Notes & Decisions

### Architectural Decisions
- **No swipe typing**: Focusing on precision and AI transcription
- **Parakeet via FluidAudio**: Local, private, fast transcription
- **UIKit for keyboard**: Better performance and control than SwiftUI
- **SwiftUI for main app**: Modern, declarative UI
- **App Group**: Required for data sharing between targets

### Known Limitations
- Keyboard extensions have ~60MB memory limit
- iOS requires app open once after restart for audio access
- Custom keyboards need Full Access for microphone
- Floating keyboard is system-controlled (automatic support)

### Future Enhancements (Post V1)
- Additional languages beyond English
- Voice command editing ("delete last sentence")
- Snippet expansion system
- Custom key remapping UI
- Sync profiles via iCloud
- Apple Watch complication for quick transcription
- Siri Shortcuts integration

---

## Development Commands Reference

```bash
# Run tests
xcodebuild test -scheme SottoVoce -destination 'platform=iOS Simulator,name=iPhone 15 Pro'

# Run specific test
xcodebuild test -scheme SottoVoce -only-testing:SottoVoceTests/ProfileManagerTests

# Build for device
xcodebuild archive -scheme SottoVoce -archivePath build/SottoVoce.xcarchive

# Code coverage
xcodebuild test -scheme SottoVoce -enableCodeCoverage YES

# Profile with Instruments
instruments -t "Time Profiler" -D trace.trace build/SottoVoce.app
```

---

## Contact & Questions

When uncertain about any decision:
- **Ask the user** before proceeding
- Document the decision and rationale
- Update this plan if scope changes

When blocked:
- **Document the blocker** clearly
- Suggest alternatives
- Ask user for direction
