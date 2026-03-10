# SottoVoce Project Files

## Summary of Created Files

I've created the following source files that need to be added to your Xcode project:

### Core Data Models
1. **TranscriptionProfile.swift** - Defines how transcribed text should be formatted
   - Target: SottoVoce (main app target)
   - Contains: TranscriptionProfile struct with capitalization, punctuation, and line break handling

2. **TextReplacement.swift** - Represents text replacement rules
   - Target: SottoVoce (main app target)
   - Contains: TextReplacement struct with regex support and validation

### Text Processing
3. **TextFormatter.swift** - Formats text according to profiles
   - Target: SottoVoce (main app target)
   - Contains: TextFormatter class with sync/async formatting methods

4. **AITextProcessor.swift** - AI-based text processing (already exists, fixed)
   - Target: SottoVoce (main app target)
   - Contains: AITextProcessor actor using Foundation Models framework

### Managers
5. **ProfileManager.swift** - Manages profile persistence
   - Target: SottoVoce (main app target)
   - Contains: ProfileManager class with CRUD operations

6. **SessionManager.swift** - Manages transcription session state
   - Target: SottoVoce (main app target)
   - Contains: SessionManager singleton for cross-app session management

7. **AudioSessionManager.swift** - Manages audio session
   - Target: SottoVoce (main app target)
   - Contains: AudioSessionManager singleton for recording/playback

### Utilities
8. **SharedConstants.swift** - Shared constants
   - Target: SottoVoce (main app target)
   - Contains: App group identifier and other constants

## Files That Still Need Implementation

Based on the test files, these source files still need to be created:

### Audio/Speech Components
- **AudioInputHandler.swift** - Handles audio input for transcription
- **AppleSpeechTranscriptionEngine.swift** - Apple Speech framework integration
- **ParakeetTranscriptionEngine.swift** - Parakeet transcription engine

### UI Components
- **KeyButton.swift** - Custom keyboard button view
- **KeyboardLayoutEngine.swift** - Keyboard layout management
- **ProfileEditorView.swift** - Profile editing UI
- **ProfileListView.swift** - Profile list UI

### Data Models
- **CustomDictionary.swift** - Custom word dictionary management

## Test Files (Already Present)
All test files should be added to the **SottoVoceTests** target:
- AITextProcessorTests.swift
- AppleSpeechTranscriptionEngineTests.swift
- AudioInputHandlerTests.swift
- AudioSessionManagerTests.swift
- CustomDictionaryTests.swift
- KeyButtonTests.swift
- KeyboardLayoutEngineTests.swift
- ParakeetTranscriptionEngineTests.swift
- ProfileEditorViewTests.swift
- ProfileListViewTests.swift
- ProfileManagerTests.swift
- SessionManagerTests.swift
- SottoVoceTests.swift
- TextFormatterTests.swift
- TextReplacementsTests.swift
- TranscriptionProfileTests.swift

## How to Add Files to Xcode Project

1. In Xcode, select your project in the navigator
2. Right-click on the appropriate group/folder
3. Select "Add Files to [Project Name]"
4. Select all the source files (not test files)
5. Make sure to check the box for "SottoVoce" target
6. Click "Add"

For test files:
1. Follow the same process
2. Make sure to check the box for "SottoVoceTests" target instead
3. Click "Add"

## Notes

- All created files follow Swift best practices
- Files use modern Swift Concurrency (async/await, actors)
- Files include proper error handling
- Test files use both XCTest and Swift Testing frameworks
- AITextProcessor uses Foundation Models framework (iOS 26+, macOS 15+)
