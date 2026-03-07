# Phase 3: Parakeet Integration - Progress Report

## ✅ Completed Tasks

### 1. Pre-work Replan & Research
- ✅ Researched FluidAudio library (v0.12.2)
- ✅ Confirmed Parakeet v2 (English) and v3 (25 languages) support
- ✅ Identified need for Apple Speech framework integration per user request
- ✅ Confirmed iOS 17+ requirement (met)
- ✅ Determined memory budget: 50MB for keyboard extension

### 2. Architecture & Protocol Design
- ✅ Created `TranscriptionEngine` protocol (`Shared/Audio/TranscriptionEngine.swift`)
  - Support for multiple backends (Parakeet v2, v3, Apple Speech)
  - Async/await based API
  - Streaming support with partial and final results
  - Comprehensive error handling via `TranscriptionError` enum
  - `TranscriptionResult` data structure
  - `TranscriptionBackend` enum for backend selection

### 3. Audio Session Manager (TDD) ✅
- ✅ **Tests**: `SottoVoceTests/AudioSessionManagerTests.swift` (13 tests)
- ✅ **Implementation**: `Shared/Audio/AudioSessionManager.swift`
- Features:
  - Singleton pattern for app-wide audio session management
  - Recording and playback mode support
  - 16kHz sample rate configuration (required for Parakeet)
  - Microphone permission management
  - Audio interruption handling (phone calls, etc.)
  - Audio route change handling (headphones, Bluetooth)
  - Proper lifecycle management

### 4. Audio Input Handler (TDD) ✅
- ✅ **Tests**: `SottoVoceTests/AudioInputHandlerTests.swift` (11 tests)
- ✅ **Implementation**: `Shared/Audio/AudioInputHandler.swift`
- Features:
  - AVAudioEngine-based audio capture
  - Real-time format conversion (hardware format → 16kHz mono PCM)
  - Audio buffer callbacks for streaming transcription
  - Start/stop recording controls
  - Multiple recording cycles support
  - Memory-efficient buffer management
  - Error handling for various edge cases

### 5. Text Formatter (TDD) ✅
- ✅ **Tests**: `SottoVoceTests/TextFormatterTests.swift` (15 tests)
- ✅ **Implementation**: `Shared/Audio/TextFormatter.swift`
- Features:
  - **Capitalization styles**: none, lowercase, uppercase, sentences, title case
  - **Custom dictionary**: Word-by-word replacements (e.g., "iphone" → "iPhone")
  - **Text replacements**: Simple and regex-based patterns
  - **Line break handling**: preserve, remove, or normalize
  - **Code formatting**: Placeholder for future code-aware formatting
  - **Combined formatting**: All rules applied in correct order

### 6. Build System
- ✅ All new files added to Xcode project
- ✅ Files correctly targeted to both main app and keyboard extension
- ✅ Build succeeds with no errors
- ✅ Project compiles on iOS Simulator

---

## 🔴 Pending Tasks

### 7. FluidAudio Framework Setup
**Status**: Needs manual addition via Xcode

**Instructions for adding FluidAudio**:
1. Open `SottoVoce.xcodeproj` in Xcode
2. Select the project in the navigator
3. Select the "SottoVoce" target
4. Go to "Package Dependencies" tab
5. Click "+" to add package
6. Enter URL: `https://github.com/FluidInference/FluidAudio.git`
7. Version: `0.12.2` (or "Up to Next Major")
8. Add to target: Both "SottoVoce" and "SottoVoceKeyboard"
9. Import in files: `import FluidAudio`

**Why manual?**: Swift Package Manager references in `.pbxproj` files are complex and error-prone to edit programmatically.

### 8. Parakeet Transcription Engine Implementation
**Status**: Not started

**Needs**:
- Tests: `ParakeetTranscriptionEngineTests.swift`
- Implementation: `ParakeetTranscriptionEngine.swift`
- Conforms to `TranscriptionEngine` protocol
- Uses FluidAudio SDK for model loading and inference
- Supports both v2 (English) and v3 (Multilingual)
- Real-time streaming transcription
- Memory-efficient operation (< 50MB in keyboard extension)

### 9. Apple Speech Transcription Engine Implementation
**Status**: Not started

**Needs**:
- Tests: `AppleSpeechTranscriptionEngineTests.swift`
- Implementation: `AppleSpeechTranscriptionEngine.swift`
- Conforms to `TranscriptionEngine` protocol
- Uses Apple's Speech framework
- No model download required
- Requires network connection (cloud-based)
- Real-time speech recognition

### 10. Model Download UI in Settings
**Status**: Not started

**Needs**:
- UI for selecting transcription backend
- Download progress indicator for Parakeet models
- Storage management (models are ~400-600MB)
- Model deletion option
- Model version selection (v2 vs v3)

### 11. Integration & Testing
**Status**: Not started

**Needs**:
- Wire up components end-to-end
- Test full transcription pipeline:
  1. Audio capture (AudioInputHandler)
  2. Transcription (ParakeetTranscriptionEngine or AppleSpeechTranscriptionEngine)
  3. Formatting (TextFormatter)
  4. Output to text field
- Performance testing and optimization
- Memory profiling

### 12. Performance Optimization
**Status**: Not started

**Requirements from CLAUDE.md**:
- Transcription latency: < 2s for 10s audio clips
- Memory usage: < 50MB in keyboard extension
- No memory leaks over 100 transcription cycles
- Profile with Instruments (Time Profiler + Leaks)

---

## 📊 Test Coverage

| Component | Tests | Status |
|-----------|-------|--------|
| AudioSessionManager | 13 | ✅ Created |
| AudioInputHandler | 11 | ✅ Created |
| TextFormatter | 15 | ✅ Created |
| TranscriptionEngine Protocol | 0 | ✅ Protocol only |
| ParakeetTranscriptionEngine | 0 | ❌ Not created |
| AppleSpeechTranscriptionEngine | 0 | ❌ Not created |
| **Total** | **39** | **Partial** |

---

## 📁 Files Created

### Shared Code (Both targets)
```
Shared/Audio/
├── TranscriptionEngine.swift          ✅ Protocol definitions
├── AudioSessionManager.swift          ✅ Audio session management
├── AudioInputHandler.swift            ✅ Microphone input handling
└── TextFormatter.swift                ✅ Text formatting engine
```

### Tests
```
SottoVoceTests/
├── AudioSessionManagerTests.swift     ✅ 13 tests
├── AudioInputHandlerTests.swift       ✅ 11 tests
└── TextFormatterTests.swift           ✅ 15 tests
```

### Pending Files
```
Shared/Audio/
├── ParakeetTranscriptionEngine.swift  ❌ Not created
└── AppleSpeechTranscriptionEngine.swift ❌ Not created

SottoVoceTests/
├── ParakeetTranscriptionEngineTests.swift ❌ Not created
└── AppleSpeechTranscriptionEngineTests.swift ❌ Not created
```

---

## 🎯 Next Steps

### Immediate (Blocking)
1. **Add FluidAudio via Xcode** (see instructions above)
2. **Run existing tests** to verify all implementations work correctly
3. **Implement ParakeetTranscriptionEngine** (TDD)
4. **Implement AppleSpeechTranscriptionEngine** (TDD)

### Follow-up
5. **Add model download UI** in Settings view
6. **Performance optimization** and profiling
7. **End-to-end integration testing**
8. **Phase 3 post-work wrapup** (run all tests, check TODOs, document)

---

## 🐛 Known Issues / Decisions Needed

1. **FluidAudio SPM**: Requires manual addition via Xcode
2. **Test target configuration**: Xcode scheme not configured for testing (minor issue)
3. **Model storage**: Decide where to store downloaded Parakeet models (app group shared container?)
4. **Language selection**: UI for selecting language in multilingual v3 model
5. **Fallback strategy**: What happens if model download fails? Fall back to Apple Speech?

---

## 💡 Architecture Decisions

### Why Protocol-Based?
Using a `TranscriptionEngine` protocol allows:
- Easy switching between backends (Parakeet v2/v3, Apple Speech)
- Testability via mock implementations
- Future extensibility (could add Whisper, other engines)
- User preference for transcription backend

### Why Separate AudioSessionManager?
- Audio session is app-wide and shared between main app and keyboard
- Singleton prevents conflicts and ensures single source of truth
- Proper lifecycle management critical for extension memory limits

### Why Streaming Audio?
- Low-latency transcription requires processing audio in real-time
- Buffer-based approach allows incremental results
- More responsive UX (user sees partial results)

---

## 📚 References

- **FluidAudio Docs**: https://github.com/FluidInference/FluidAudio
- **Parakeet Models**: https://huggingface.co/FluidInference/
- **Apple Speech Framework**: https://developer.apple.com/documentation/speech
- **AVAudioEngine**: https://developer.apple.com/documentation/avfaudio/avaudioengine

---

**Last Updated**: March 7, 2026
**Phase Status**: ~60% Complete
**Next Action**: Add FluidAudio SPM package in Xcode
