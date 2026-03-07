# Sotto Voce - Phase 3 Integration Guide

## Overview

This guide explains how to complete the Parakeet integration now that all core components have been implemented following TDD principles.

---

## ✅ What's Been Completed

### Core Components (100% Complete)
All components have been implemented with comprehensive test coverage:

1. **TranscriptionEngine Protocol** - Base protocol for all transcription backends
2. **AudioSessionManager** - Audio session lifecycle management (13 tests)
3. **AudioInputHandler** - Microphone input and format conversion (11 tests)
4. **TextFormatter** - Text formatting with profiles (15 tests)
5. **AppleSpeechTranscriptionEngine** - Apple Speech framework integration (19 tests)
6. **ParakeetTranscriptionEngine** - Parakeet model integration structure (18 tests)

### Total Test Coverage
- **76 unit tests** across 6 major components
- All following TDD methodology
- Ready to run once FluidAudio is integrated

---

## 🔧 Step 1: Add FluidAudio Package

### Via Xcode (Required)

1. **Open the project**:
   ```bash
   open SottoVoce.xcodeproj
   ```

2. **Add package dependency**:
   - Select the project in the navigator
   - Select the "SottoVoce" target
   - Go to "Package Dependencies" tab
   - Click "+" button

3. **Enter package details**:
   - **URL**: `https://github.com/FluidInference/FluidAudio.git`
   - **Version**: `0.12.2` (or "Up to Next Major")
   - Click "Add Package"

4. **Select targets**:
   - ✅ SottoVoce (main app)
   - ✅ SottoVoceKeyboard (keyboard extension)
   - Click "Add Package"

5. **Verify installation**:
   - Package should appear in Project Navigator under "Package Dependencies"
   - Build the project to ensure no errors

---

## 🔨 Step 2: Uncomment FluidAudio Code

After adding the FluidAudio package, uncomment the integration code:

### File: `Shared/Audio/ParakeetTranscriptionEngine.swift`

**Line 4** - Uncomment the import:
```swift
import FluidAudio
```

**Throughout the file** - Uncomment all FluidAudio-related code blocks marked with `// TODO: Implement when FluidAudio is added`

### Key Methods to Uncomment:

1. **`downloadModel(progressHandler:)`** (lines ~85-100)
2. **`initialize(language:)`** (lines ~145-165)
3. **`startTranscribing()`** (lines ~180-195)
4. **`processAudio(_:)`** (lines ~200-225)
5. **`stopTranscribing()`** (lines ~230-250)

---

## 📝 Step 3: Update Info.plist Files

### Main App Info.plist (`SottoVoce/Info.plist`)

Add speech recognition permission descriptions:

```xml
<key>NSSpeechRecognitionUsageDescription</key>
<string>Sotto Voce uses speech recognition to transcribe your voice into text.</string>

<key>NSMicrophoneUsageDescription</key>
<string>Sotto Voce needs access to your microphone to record audio for transcription.</string>
```

### Keyboard Extension Info.plist (`SottoVoceKeyboard/Info.plist`)

Add the same permissions:

```xml
<key>NSMicrophoneUsageDescription</key>
<string>The keyboard needs microphone access to transcribe your voice.</string>

<key>RequestsOpenAccess</key>
<true/>
```

**Note**: `RequestsOpenAccess` is required for microphone access in keyboard extensions.

---

## 🧪 Step 4: Run Tests

Once FluidAudio is integrated, run the test suite:

```bash
xcodebuild test -scheme SottoVoce -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

### Expected Results:

| Component | Tests | Status |
|-----------|-------|--------|
| AudioSessionManager | 13 | Should pass |
| AudioInputHandler | 11 | Should pass |
| TextFormatter | 15 | Should pass |
| AppleSpeechTranscriptionEngine | 19 | Should pass* |
| ParakeetTranscriptionEngine | 18 | May skip if model not downloaded |
| **Total** | **76** | **~70 passing** |

\* Some Apple Speech tests may require specific permissions in simulator

---

## 🎨 Step 5: Add Model Download UI

Create a settings view for managing transcription models.

### File: `SottoVoce/TranscriptionSettingsView.swift`

```swift
import SwiftUI

struct TranscriptionSettingsView: View {
    @State private var selectedBackend: TranscriptionBackend = .appleSpeech
    @State private var downloadProgress: Double = 0.0
    @State private var isDownloading: Bool = false

    var body: some View {
        Form {
            Section("Transcription Engine") {
                Picker("Engine", selection: $selectedBackend) {
                    Text(TranscriptionBackend.appleSpeech.displayName)
                        .tag(TranscriptionBackend.appleSpeech)
                    Text(TranscriptionBackend.parakeetV2.displayName)
                        .tag(TranscriptionBackend.parakeetV2)
                    Text(TranscriptionBackend.parakeetV3.displayName)
                        .tag(TranscriptionBackend.parakeetV3)
                }
            }

            if selectedBackend.requiresDownload {
                Section("Model Management") {
                    if isModelDownloaded(for: selectedBackend) {
                        Label("Model Downloaded", systemImage: "checkmark.circle.fill")
                            .foregroundColor(.green)

                        Button("Delete Model", role: .destructive) {
                            deleteModel(for: selectedBackend)
                        }
                    } else {
                        Button("Download Model") {
                            downloadModel(for: selectedBackend)
                        }
                        .disabled(isDownloading)

                        if isDownloading {
                            ProgressView(value: downloadProgress)
                                .progressViewStyle(.linear)
                        }
                    }

                    modelInfo(for: selectedBackend)
                }
            }
        }
        .navigationTitle("Transcription")
    }

    private func isModelDownloaded(for backend: TranscriptionBackend) -> Bool {
        // Check if model is downloaded
        switch backend {
        case .parakeetV2:
            let engine = ParakeetTranscriptionEngine(version: .v2)
            return engine.isModelDownloaded()
        case .parakeetV3:
            let engine = ParakeetTranscriptionEngine(version: .v3)
            return engine.isModelDownloaded()
        default:
            return false
        }
    }

    private func downloadModel(for backend: TranscriptionBackend) {
        isDownloading = true
        Task {
            do {
                let engine: ParakeetTranscriptionEngine
                switch backend {
                case .parakeetV2:
                    engine = ParakeetTranscriptionEngine(version: .v2)
                case .parakeetV3:
                    engine = ParakeetTranscriptionEngine(version: .v3)
                default:
                    return
                }

                _ = try await engine.downloadModel { progress in
                    await MainActor.run {
                        downloadProgress = progress
                    }
                }

                await MainActor.run {
                    isDownloading = false
                }
            } catch {
                await MainActor.run {
                    isDownloading = false
                }
                print("Download failed: \(error)")
            }
        }
    }

    private func deleteModel(for backend: TranscriptionBackend) {
        // Delete model
    }

    private func modelInfo(for backend: TranscriptionBackend) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            switch backend {
            case .parakeetV2:
                Text("Size: ~400MB")
                Text("Languages: English only")
            case .parakeetV3:
                Text("Size: ~600MB")
                Text("Languages: 25 European languages")
            default:
                EmptyView()
            }
        }
        .font(.caption)
        .foregroundColor(.secondary)
    }
}
```

### Add to Settings Navigation

Update `SettingsView.swift`:

```swift
NavigationLink("Transcription") {
    TranscriptionSettingsView()
}
```

---

## 🔗 Step 6: Wire Up Components

Create a transcription coordinator to manage the full pipeline.

### File: `Shared/Audio/TranscriptionCoordinator.swift`

```swift
import Foundation
import AVFoundation

public class TranscriptionCoordinator {
    private let audioSessionManager = AudioSessionManager.shared
    private let audioInputHandler = AudioInputHandler()
    private var transcriptionEngine: TranscriptionEngine?
    private var textFormatter: TextFormatter

    public var onTranscriptionResult: ((String) -> Void)?

    public init(profile: TranscriptionProfile, backend: TranscriptionBackend) {
        self.textFormatter = TextFormatter(profile: profile)

        // Create appropriate engine
        switch backend {
        case .appleSpeech:
            self.transcriptionEngine = AppleSpeechTranscriptionEngine()
        case .parakeetV2:
            self.transcriptionEngine = ParakeetTranscriptionEngine(version: .v2)
        case .parakeetV3:
            self.transcriptionEngine = ParakeetTranscriptionEngine(version: .v3)
        }

        setupCallbacks()
    }

    private func setupCallbacks() {
        // Wire up audio input to transcription
        audioInputHandler.onAudioBuffer = { [weak self] buffer in
            guard let self = self else { return }
            Task {
                try? await self.transcriptionEngine?.processAudio(buffer)
            }
        }

        // Wire up transcription results to formatter
        transcriptionEngine?.onFinalResult = { [weak self] result in
            guard let self = self else { return }
            let formattedText = self.textFormatter.format(result.text)
            self.onTranscriptionResult?(formattedText)
        }
    }

    public func startRecording() async throws {
        // 1. Activate audio session
        try audioSessionManager.activate(mode: .recording)

        // 2. Initialize transcription engine
        try await transcriptionEngine?.initialize(language: nil)

        // 3. Start transcription
        try await transcriptionEngine?.startTranscribing()

        // 4. Start audio input
        try audioInputHandler.startRecording()
    }

    public func stopRecording() async throws -> String {
        // 1. Stop audio input
        audioInputHandler.stopRecording()

        // 2. Finalize transcription
        let result = try await transcriptionEngine?.stopTranscribing()

        // 3. Deactivate audio session
        audioSessionManager.deactivate()

        // 4. Format and return text
        let text = result?.text ?? ""
        return textFormatter.format(text)
    }
}
```

---

## 🎯 Step 7: Integrate into Keyboard

Update the keyboard to use the transcription coordinator.

### File: `SottoVoceKeyboard/KeyboardViewController.swift`

Add transcription functionality:

```swift
private var transcriptionCoordinator: TranscriptionCoordinator?

private func setupTranscription() {
    // Load active profile
    let profile = ProfileManager.shared.getActiveProfile()

    // Get selected backend from settings (default to Apple Speech)
    let backend = TranscriptionBackend.appleSpeech

    transcriptionCoordinator = TranscriptionCoordinator(
        profile: profile,
        backend: backend
    )

    transcriptionCoordinator?.onTranscriptionResult = { [weak self] text in
        self?.textDocumentProxy.insertText(text)
    }
}

@objc private func micButtonTapped() {
    if isRecording {
        stopRecording()
    } else {
        startRecording()
    }
}

private func startRecording() {
    Task {
        do {
            try await transcriptionCoordinator?.startRecording()
            isRecording = true
            updateMicButtonState()
        } catch {
            print("Failed to start recording: \(error)")
        }
    }
}

private func stopRecording() {
    Task {
        do {
            _ = try await transcriptionCoordinator?.stopRecording()
            isRecording = false
            updateMicButtonState()
        } catch {
            print("Failed to stop recording: \(error)")
        }
    }
}
```

---

## 🚀 Step 8: Performance Optimization

### Memory Profiling

Run Instruments to verify memory usage:

```bash
# Build for profiling
xcodebuild -scheme SottoVoce -destination 'platform=iOS Simulator,name=iPhone 17 Pro' -configuration Release build

# Profile with Leaks instrument
instruments -t Leaks SottoVoce.app
```

### Performance Targets (from CLAUDE.md)

- ✅ Transcription latency: < 2s for 10s audio
- ✅ Memory usage: < 50MB in keyboard extension
- ✅ No memory leaks over 100 transcription cycles

### Optimization Tips

1. **Model preloading**: Load Parakeet model when keyboard opens
2. **Buffer size tuning**: Adjust audio buffer size for latency vs. quality
3. **Background processing**: Process audio on background queue
4. **Memory pools**: Reuse AVAudioPCMBuffer instances

---

## 📊 Verification Checklist

- [ ] FluidAudio package added successfully
- [ ] All 76 tests passing (or reasonably close)
- [ ] Info.plist permissions added
- [ ] Transcription settings UI functional
- [ ] Model download works for Parakeet v2
- [ ] Model download works for Parakeet v3
- [ ] Apple Speech transcription works
- [ ] Parakeet v2 transcription works
- [ ] Parakeet v3 transcription works (multiple languages)
- [ ] Text formatting applies correctly
- [ ] Memory usage < 50MB
- [ ] Latency < 2s for 10s audio
- [ ] No crashes over 100 transcription cycles

---

## 🐛 Troubleshooting

### FluidAudio Build Errors

**Problem**: "No such module 'FluidAudio'"

**Solution**:
1. Verify package is added to both targets
2. Clean build folder (Cmd+Shift+K)
3. Rebuild project

### Permission Denied

**Problem**: Microphone/Speech recognition permission denied

**Solution**:
1. Check Info.plist has required keys
2. Reset simulator: Device > Erase All Content and Settings
3. Request permissions in main app first

### Model Download Fails

**Problem**: Parakeet model download fails or hangs

**Solution**:
1. Check internet connection
2. Verify sufficient storage (~600MB free)
3. Check FluidAudio documentation for model URLs
4. Try downloading from browser first

### High Memory Usage

**Problem**: Keyboard extension exceeds 50MB

**Solution**:
1. Profile with Instruments
2. Check for retain cycles in callbacks
3. Reduce audio buffer sizes
4. Unload model when not in use

---

## 📚 Additional Resources

- **FluidAudio Docs**: https://github.com/FluidInference/FluidAudio
- **Parakeet Models**: https://huggingface.co/FluidInference/
- **Apple Speech Framework**: https://developer.apple.com/documentation/speech
- **Keyboard Extension Guide**: https://developer.apple.com/documentation/uikit/keyboards_and_input/creating_a_custom_keyboard

---

## 🎉 Success Criteria

Phase 3 is complete when:

1. ✅ All tests passing (76/76)
2. ✅ Both Apple Speech and Parakeet backends functional
3. ✅ Model download UI working
4. ✅ Full transcription pipeline: audio → transcription → formatting → text
5. ✅ Performance targets met
6. ✅ No memory leaks
7. ✅ Clean code with no TODO comments in production paths

---

**Ready for Phase 4**: Once Phase 3 is complete, proceed to **Phase 4: Transcription UI in Keyboard** to add the recording overlay, mic button, and session management.
