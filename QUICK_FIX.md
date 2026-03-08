# Quick Fix: Add Missing Files to Xcode (5 minutes)

## The Problem

Phase 3 & 4 files exist on disk but aren't in the Xcode project file, causing build errors.

## The Solution (Using Xcode)

### Step 1: Open Project
```bash
open SottoVoce.xcodeproj
```

### Step 2: Add Phase 3 Audio Files

1. In Xcode, right-click on **`Shared/Audio`** folder in Project Navigator
2. Select **"Add Files to SottoVoce..."**
3. Navigate to the project's `Shared/Audio/` folder (or select files from the Finder)
4. Select these files (hold Cmd to select multiple):
   - ✅ `AudioInputHandler.swift`
   - ✅ `TextFormatter.swift`
   - ✅ `AppleSpeechTranscriptionEngine.swift`
   - ✅ `ParakeetTranscriptionEngine.swift`

5. In the dialog, check these targets:
   - ☑️ **SottoVoce** (main app)
   - ☑️ **SottoVoceKeyboard** (keyboard extension)

6. Click **"Add"**

### Step 3: Add Phase 4 Files (Already partially done)

The files `SessionManager.swift` and `RecordingView.swift` ARE in the project, but let's verify their targets:

1. Click on **`SessionManager.swift`** in Project Navigator
2. In the File Inspector (right sidebar), under **"Target Membership"**:
   - ☑️ SottoVoce
   - ☑️ SottoVoceKeyboard

3. Click on **`RecordingView.swift`**
4. Check target:
   - ☑️ SottoVoceKeyboard (only)

5. If `SessionManagerTests.swift` exists, verify:
   - Right-click `SottoVoceTests` folder → "Add Files..."
   - Select `SessionManagerTests.swift`
   - Check: ☑️ SottoVoceTests

### Step 4: Build

Press **Cmd+B** or:
```bash
xcodebuild -scheme SottoVoce -destination 'platform=iOS Simulator,name=iPhone 15 Pro' build
```

## Expected Result

✅ Build succeeds
✅ All files compiled
✅ Ready to test Phase 4!

---

## Alternative: Command Line (If you prefer)

I can try to write a more robust script, but Xcode GUI is honestly the safest/fastest way for this.

The `.pbxproj` file is notoriously finicky and easy to corrupt with manual edits.
