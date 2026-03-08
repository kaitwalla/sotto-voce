# Phase 4: Transcription UI in Keyboard - Implementation Summary

## Overview

Phase 4 adds the transcription UI to the keyboard, including:
- ✅ Mic button with tap handling
- ✅ Session management (Wispr Flow-style)
- ✅ Full-screen recording view with pulse animation + timer
- ✅ Profile selector in recording view
- ✅ Full transcription pipeline integration

---

## Files Created/Modified

### New Files (Need to be added to Xcode project)

#### 1. `Shared/Managers/SessionManager.swift`
- **Purpose**: Tracks transcription session state across app and keyboard extension
- **Key Features**:
  - Stores session state in shared UserDefaults
  - 1-hour session timeout
  - Methods: `activateSession()`, `deactivateSession()`, `isSessionActive`, `refreshSession()`
- **Targets**: Add to both `SottoVoce` and `SottoVoceKeyboard` targets

#### 2. `Shared/Views/RecordingView.swift`
- **Purpose**: Full-screen recording UI with all transcription controls
- **Key Features**:
  - Recording state machine (idle → recording → processing → completed/error)
  - Pulsing circular animation (reacts to audio amplitude)
  - Timer showing elapsed time
  - Profile selector button
  - Stop/Cancel buttons
  - Integration with AudioInputHandler + TranscriptionEngine + TextFormatter
- **Targets**: Add to `SottoVoceKeyboard` target only

#### 3. `SottoVoceTests/SessionManagerTests.swift`
- **Purpose**: Unit tests for SessionManager
- **Tests**: 6 tests covering activation, deactivation, persistence, refresh
- **Target**: Add to `SottoVoceTests` target only

### Modified Files

#### 1. `Shared/Layout/KeyboardLayoutEngine.swift`
- ✅ Added `.microphone` to `SpecialKeyType` enum
- ✅ Updated mic key generation to use `.special(.microphone)` instead of `.character`

#### 2. `Shared/Views/KeyboardContainerView.swift`
- ✅ Added `handleSpecialKey` case for `.microphone`
- ✅ Added `handleMicrophoneButton()` method
- ✅ Added session check logic
- ✅ Added `showSessionActivationAlert()` for first-tap flow
- ✅ Added `showRecordingView()` to display recording UI
- ✅ Added `hideRecordingView()` and `insertTranscribedText()`
- ✅ Properties: `recordingView`, `sessionManager`

#### 3. `SottoVoce/ContentView.swift`
- ✅ Added "Transcription Session" section to TestView
- ✅ Shows session status (Active/Inactive)
- ✅ "Activate Session" / "Deactivate Session" button
- ✅ Instructions for users

---

## How It Works

### Recording Flow

```
┌─────────────────────────────────────────────────────────┐
│ User taps mic button (⦿) in keyboard toolbar          │
└──────────────────┬──────────────────────────────────────┘
                   │
                   ▼
         ┌─────────────────────┐
         │ Session active?     │
         └──────┬──────────────┘
                │
       ┌────────┴────────┐
       │ NO              │ YES
       ▼                 ▼
┌─────────────────┐  ┌────────────────────────┐
│ Show alert:     │  │ Show RecordingView     │
│ "Please open    │  │ (full-screen takeover) │
│  the app to     │  │                        │
│  activate"      │  └──────────┬─────────────┘
└─────────────────┘             │
                                ▼
                   ┌────────────────────────┐
                   │ Start recording:       │
                   │ - Initialize engine    │
                   │ - Activate audio       │
                   │ - Start AudioInputHandler │
                   │ - Show pulse animation │
                   │ - Start timer          │
                   └──────────┬─────────────┘
                              │
                              ▼
                   ┌────────────────────────┐
                   │ User taps "Stop"       │
                   └──────────┬─────────────┘
                              │
                              ▼
                   ┌────────────────────────┐
                   │ Process transcription: │
                   │ - Stop audio input     │
                   │ - Finalize engine      │
                   │ - Apply TextFormatter  │
                   └──────────┬─────────────┘
                              │
                              ▼
                   ┌────────────────────────┐
                   │ Insert formatted text  │
                   │ into text field        │
                   └──────────┬─────────────┘
                              │
                              ▼
                   ┌────────────────────────┐
                   │ Hide RecordingView     │
                   │ Return to keyboard     │
                   └────────────────────────┘
```

### Session Management (Wispr Flow Style)

**First Time**:
1. User enables dictation in Settings (shows mic button)
2. User taps mic button → Alert: "Please open the app"
3. User opens main app → Taps "Activate Session" button
4. Session is now active for 1 hour

**After Session Active**:
1. User taps mic button → Immediately shows RecordingView
2. Recording starts right away
3. Session auto-refreshes with each use

---

## To Complete Phase 4

### Step 1: Add New Files to Xcode Project

**Option A: Using Xcode GUI (Recommended)**

#### Phase 4 New Files:
1. Open `SottoVoce.xcodeproj` in Xcode
2. Right-click on `Shared/Managers` folder → "Add Files to SottoVoce..."
   - Select `SessionManager.swift`
   - Check targets: ☑️ `SottoVoce` + ☑️ `SottoVoceKeyboard`
   - Click "Add"

3. Right-click on `Shared/Views` folder → "Add Files to SottoVoce..."
   - Select `RecordingView.swift`
   - Check target: ☑️ `SottoVoceKeyboard`
   - Click "Add"

4. Right-click on `SottoVoceTests` → "Add Files to SottoVoce..."
   - Select `SessionManagerTests.swift`
   - Check target: ☑️ `SottoVoceTests`
   - Click "Add"

#### Phase 3 Files (Need Keyboard Target):

The following Phase 3 files exist but need to be added to the **SottoVoceKeyboard** target:

5. Select `Shared/Audio/AudioInputHandler.swift` in project navigator
   - In File Inspector (right sidebar), under "Target Membership"
   - Check: ☑️ `SottoVoceKeyboard`

6. Select `Shared/Audio/TextFormatter.swift`
   - Check: ☑️ `SottoVoceKeyboard`

7. Select `Shared/Audio/AppleSpeechTranscriptionEngine.swift`
   - Check: ☑️ `SottoVoceKeyboard`

8. Select `Shared/Audio/ParakeetTranscriptionEngine.swift`
   - Check: ☑️ `SottoVoceKeyboard` (if using Parakeet)

**Option B: Command Line**
```bash
# This is complex with .pbxproj files - GUI is easier!
# But if you must, you'll need to edit SottoVoce.xcodeproj/project.pbxproj manually
```

### Step 2: Build and Test

```bash
# Build
xcodebuild -scheme SottoVoce -destination 'platform=iOS Simulator,name=iPhone 17 Pro' build

# Run tests
xcodebuild test -scheme SottoVoce -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

### Step 3: Manual Testing

1. **Enable Dictation**:
   - Run app → Settings tab
   - Toggle "Enable Dictation" ON
   - Keyboard should now show mic button (⦿)

2. **Test Session Activation**:
   - Open keyboard (tap text field in Test tab)
   - Tap mic button → Should show alert
   - Go back to app → Tap "Activate Session"
   - Return to keyboard → Tap mic button again
   - Should now show RecordingView!

3. **Test Recording Flow**:
   - Grant microphone permission when prompted
   - Tap mic button → RecordingView appears
   - Speak into microphone
   - Watch: Pulse animation reacts, timer counts up
   - Tap "Stop" → Text should be transcribed and inserted

4. **Test Profile Switcher**:
   - While in RecordingView, tap profile name at top
   - Should show list of available profiles
   - Select different profile
   - Recording should use that profile's formatting

---

## Architecture Notes

### Why Full-Screen Recording View?

- **Cleaner UX**: Dedicated recording interface without cluttering keyboard
- **Better visibility**: Large pulse animation + timer easy to see
- **Profile switching**: More room for profile selector
- **Cancelable**: Easy to cancel without accidentally typing

### Why Session Management?

- **iOS Restriction**: Keyboard extensions with Full Access need explicit user activation
- **Security**: Prevents rogue keyboards from recording without user knowledge
- **Battery**: Session timeout prevents perpetual microphone access
- **Wispr Flow Inspired**: Proven UX pattern from Wispr Flow app

### State Machine

`RecordingView` uses a proper state machine to prevent invalid transitions:

```swift
enum RecordingState {
    case idle        // Initial state, ready to record
    case recording   // Actively recording audio
    case processing  // Transcribing (engine working)
    case completed   // Successfully transcribed
    case error(String) // Failed with error message
}
```

Only valid transitions:
- `idle` → `recording` (start recording)
- `recording` → `processing` (stop button tapped)
- `processing` → `completed` (transcription success)
- `processing` → `error` (transcription failed)
- Any state → `idle` (cancel button)

---

## Known Limitations

1. **Microphone Permission**: Must be granted via Settings (iOS system prompt)
2. **Full Access Required**: Keyboard must have "Allow Full Access" enabled
3. **Session Timeout**: 1 hour (can be adjusted in SessionManager)
4. **No URL Scheme**: Currently using alert instead of direct app opening
5. **Profile Selector**: Uses UIAlertController (can't be styled/customized much)

---

## Future Enhancements (Post-Phase 4)

- [ ] Direct URL scheme to open app (instead of alert)
- [ ] Custom profile picker UI (instead of alert)
- [ ] Waveform visualization (currently just pulse)
- [ ] Voice commands during recording ("delete last word", etc.)
- [ ] Recording history/playback
- [ ] Multiple language selection in-keyboard

---

## Testing Checklist

- [ ] Mic button appears when dictation enabled
- [ ] Mic button hidden when dictation disabled
- [ ] First tap shows session activation alert
- [ ] Session activation in main app works
- [ ] Second tap shows RecordingView
- [ ] Pulse animation starts when recording
- [ ] Timer counts up during recording
- [ ] Stop button finalizes transcription
- [ ] Cancel button dismisses recording
- [ ] Transcribed text inserts into text field
- [ ] Text formatting applies (based on active profile)
- [ ] Profile selector shows all profiles
- [ ] Profile switching works mid-recording
- [ ] Microphone permission prompt appears
- [ ] Session expires after 1 hour
- [ ] Memory usage stays under 60MB

---

## Phase 4 Completion Status

**Implementation**: ✅ 100% Complete
**Files Added to Xcode**: ⏳ Pending (manual step)
**Build Status**: ⏳ Pending (will work after files added)
**Testing**: ⏳ Pending (after build succeeds)

**Next Steps**:
1. Add files to Xcode project (5 minutes)
2. Build and fix any remaining issues (10 minutes)
3. Test on simulator (15 minutes)
4. Phase 4 complete! 🎉

---

**Ready for Phase 5**: Main App - Profile Management UI
