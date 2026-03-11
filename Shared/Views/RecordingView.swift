import UIKit
import AVFoundation

/// Recording state machine
enum RecordingState: Equatable {
    case idle
    case recording
    case processing
    case completed
    case error(String)
}

/// View that displays recording UI with pulse animation, timer, and profile selector
class RecordingView: UIView {

    // MARK: - Properties

    private var state: RecordingState = .idle {
        didSet {
            updateUIForState()
        }
    }

    private var recordingStartTime: Date?
    private var timer: Timer?
    private var elapsedTime: TimeInterval = 0

    // Callbacks
    var onCancel: (() -> Void)?
    var onComplete: ((String) -> Void)? // Called with transcribed text

    // Audio components
    private let audioSessionManager = AudioSessionManager.shared
    private let audioInputHandler = AudioInputHandler()
    private var transcriptionEngine: TranscriptionEngine?
    private var textFormatter: TextFormatter?
    private var activeProfile: TranscriptionProfile?

    // UI Components
    private let waveformView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private var waveformBars: [CAShapeLayer] = []
    private var waveformTimers: [Timer] = []
    private var currentAmplitude: CGFloat = 0.0

    // Theme configuration
    private var currentTheme: ColorTheme = .rainbow {
        didSet {
            updateThemeColors()
        }
    }

    private let timerLabel: UILabel = {
        let label = UILabel()
        label.font = UIFont.monospacedSystemFont(ofSize: 17, weight: .medium)
        label.textAlignment = .right
        label.textColor = .label
        label.text = "0:00"
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let profileButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Default", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 17, weight: .medium)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let stopButton: UIButton = {
        let button = UIButton(type: .custom)
        var config = UIButton.Configuration.filled()
        config.title = "Stop"
        config.baseForegroundColor = .white
        config.baseBackgroundColor = .systemRed
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20)
        button.configuration = config
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let cancelButton: UIButton = {
        let button = UIButton(type: .custom)
        var config = UIButton.Configuration.gray()
        config.title = "Cancel"
        config.cornerStyle = .medium
        config.contentInsets = NSDirectionalEdgeInsets(top: 12, leading: 20, bottom: 12, trailing: 20)
        button.configuration = config
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)

        // Load saved theme preference
        if let defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier),
           let themeString = defaults.string(forKey: "colorTheme"),
           let theme = ColorTheme(rawValue: themeString) {
            currentTheme = theme
        }

        setupUI()
        setupActions()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        timer?.invalidate()
        waveformTimers.forEach { $0.invalidate() }
    }

    // MARK: - UI Setup

    private func setupUI() {
        // Match keyboard blur effect (Liquid Glass on iOS 26+)
        let reduceTransparency = UIAccessibility.isReduceTransparencyEnabled

        let blurEffect: UIBlurEffect
        if #available(iOS 26.0, *) {
            if reduceTransparency {
                // Use thicker material when Reduce Liquid Glass is enabled
                blurEffect = UIBlurEffect(style: .systemThickMaterial)
            } else {
                // Use Liquid Glass material for iOS 26+
                blurEffect = UIBlurEffect(style: .systemUltraThinMaterial)
            }
        } else if #available(iOS 13.0, *) {
            blurEffect = UIBlurEffect(style: reduceTransparency ? .systemMaterial : .systemChromeMaterial)
        } else {
            blurEffect = UIBlurEffect(style: .extraLight)
        }

        let blurView = UIVisualEffectView(effect: blurEffect)
        blurView.frame = bounds
        blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        // Apply Liquid Glass opacity matching keyboard
        if #available(iOS 26.0, *) {
            if reduceTransparency {
                // Higher opacity (more opaque) when accessibility setting is on
                blurView.alpha = traitCollection.userInterfaceStyle == .dark ? 0.85 : 0.90
            } else {
                // Standard Liquid Glass opacity
                blurView.alpha = traitCollection.userInterfaceStyle == .dark ? 0.20 : 0.30
            }
        }

        addSubview(blurView)

        // Add all UI elements on top of blur
        addSubview(profileButton)
        addSubview(timerLabel)
        addSubview(waveformView)
        addSubview(stopButton)
        addSubview(cancelButton)

        // Create button container for side-by-side layout
        let buttonStack = UIStackView(arrangedSubviews: [cancelButton, stopButton])
        buttonStack.axis = .horizontal
        buttonStack.spacing = 12
        buttonStack.distribution = .fillEqually
        buttonStack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(buttonStack)

        NSLayoutConstraint.activate([
            // Profile button top left
            profileButton.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 8),
            profileButton.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 16),

            // Timer top right
            timerLabel.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 8),
            timerLabel.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -16),

            // Waveform view (center) - full width, no margins
            waveformView.leadingAnchor.constraint(equalTo: leadingAnchor),
            waveformView.trailingAnchor.constraint(equalTo: trailingAnchor),
            waveformView.centerYAnchor.constraint(equalTo: centerYAnchor),
            waveformView.heightAnchor.constraint(equalToConstant: 80),

            // Button stack at bottom (side-by-side)
            buttonStack.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -16),
            buttonStack.leadingAnchor.constraint(equalTo: safeAreaLayoutGuide.leadingAnchor, constant: 16),
            buttonStack.trailingAnchor.constraint(equalTo: safeAreaLayoutGuide.trailingAnchor, constant: -16),
            buttonStack.heightAnchor.constraint(equalToConstant: 44)
        ])

        // Set up waveform animation
        setupWaveformAnimation()
    }

    private func setupWaveformAnimation() {
        // Create multiple flowing wavy lines (but don't start animation yet)
        let numberOfLines = 8
        let themeColors = currentTheme.waveformColors

        for i in 0..<numberOfLines {
            let waveLayer = CAShapeLayer()
            waveLayer.lineWidth = 2.5
            waveLayer.fillColor = UIColor.clear.cgColor
            waveLayer.lineCap = .round
            waveLayer.lineJoin = .round

            // Use theme color for this wave line
            let color = themeColors[i]
            waveLayer.strokeColor = color.cgColor

            waveformView.layer.addSublayer(waveLayer)
            waveformBars.append(waveLayer)
        }

        // Note: Animation will start when recording actually begins
    }

    private func stopWaveformAnimation() {
        // Stop all animation timers
        waveformTimers.forEach { $0.invalidate() }
        waveformTimers.removeAll()
    }

    private func startWaveformAnimation() {
        // Stop any existing animation first
        stopWaveformAnimation()

        // Animate each wave line with different phase offsets
        for (index, waveLayer) in waveformBars.enumerated() {
            let waveTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self, weak waveLayer] _ in
                guard let self = self, let waveLayer = waveLayer else { return }

                let width = self.waveformView.bounds.width
                let height = self.waveformView.bounds.height
                let lineHeight = height / CGFloat(self.waveformBars.count)
                let yPosition = lineHeight * CGFloat(index) + lineHeight / 2

                let path = UIBezierPath()
                path.move(to: CGPoint(x: 0, y: yPosition))

                // Create wavy line with amplitude based on voice input
                let frequency = 0.015 + CGFloat(index) * 0.002  // Different frequency per line
                // Amplitude responds to voice: quiet = 3-5, loud = 20-25
                // Increased range for more visible animation
                let baseAmplitude = 3 + (self.currentAmplitude * 22)
                let amplitude = baseAmplitude + CGFloat.random(in: -1...1)  // Small random variation
                let phase = Date().timeIntervalSince1970 * 3 + Double(index) * 0.8  // Moving phase

                // Shiver parameters (high-frequency tremor)
                let shiverFrequency: CGFloat = 0.3 + CGFloat(index) * 0.05  // Much higher frequency than main wave
                let shiverPhase = Date().timeIntervalSince1970 * 8 + Double(index) * 1.2  // Faster movement
                let maxShiverAmplitude = self.currentAmplitude * 25  // Shiver intensity scales with voice (very dramatic and sensitive)

                for x in stride(from: 0, through: width, by: 2) {
                    // Calculate shiver envelope (0 → 1 → stay → 0)
                    let normalizedX = x / width  // 0.0 to 1.0
                    let shiverEnvelope: CGFloat
                    if normalizedX < 0.15 {
                        // Ramp up: 0% to 15%
                        shiverEnvelope = normalizedX / 0.15
                    } else if normalizedX < 0.85 {
                        // Stay at 100%: 15% to 85%
                        shiverEnvelope = 1.0
                    } else {
                        // Ramp down: 85% to 100%
                        shiverEnvelope = 1.0 - ((normalizedX - 0.85) / 0.15)
                    }

                    // Main wave
                    let mainWave = sin(CGFloat(x) * frequency + CGFloat(phase)) * amplitude

                    // Shiver wave (high-frequency, modulated by envelope and voice amplitude)
                    let shiver = sin(CGFloat(x) * shiverFrequency + CGFloat(shiverPhase)) * maxShiverAmplitude * shiverEnvelope

                    // Combine main wave + shiver
                    let y = yPosition + mainWave + shiver
                    path.addLine(to: CGPoint(x: x, y: y))
                }

                waveLayer.path = path.cgPath
            }

            waveformTimers.append(waveTimer)
            RunLoop.current.add(waveTimer, forMode: .common)
        }
    }

    private var waveformUpdateCount = 0

    private func updateWaveformWithAudio(_ buffer: AVAudioPCMBuffer) {
        // Calculate RMS amplitude from audio buffer
        guard let channelData = buffer.floatChannelData?[0] else {
            return
        }
        let frameLength = Int(buffer.frameLength)

        var sum: Float = 0
        for i in 0..<frameLength {
            sum += channelData[i] * channelData[i]
        }
        let rms = sqrt(sum / Float(frameLength))

        // Log every 30 updates (~1 second) to avoid spam
        waveformUpdateCount += 1
        if waveformUpdateCount % 30 == 0 {
        }

        // Smooth the amplitude changes
        // Increased scaling: rms * 35 for highly sensitive animation
        DispatchQueue.main.async {
            let targetAmplitude = CGFloat(min(rms * 35, 1.0))  // Scale and cap at 1.0
            self.currentAmplitude = self.currentAmplitude * 0.7 + targetAmplitude * 0.3  // Smooth transition

            // Log current amplitude every 30 updates
            if self.waveformUpdateCount % 30 == 0 {
            }
        }
    }

    private func setupActions() {
        stopButton.addTarget(self, action: #selector(stopButtonTapped), for: .touchUpInside)
        cancelButton.addTarget(self, action: #selector(cancelButtonTapped), for: .touchUpInside)
        profileButton.addTarget(self, action: #selector(profileButtonTapped), for: .touchUpInside)
    }

    // MARK: - Public Methods

    /// Set the color theme for waveform and buttons
    func setTheme(_ theme: ColorTheme) {
        currentTheme = theme
    }

    /// Start recording
    func startRecording() async throws {

        // Check microphone permission
        let hasPerm = audioSessionManager.hasMicrophonePermission()

        guard hasPerm else {
            throw TranscriptionError.permissionDenied
        }


        // Load active profile
        let profile = ProfileManager.shared.getActiveProfile()
        activeProfile = profile
        textFormatter = TextFormatter(profile: profile)
        profileButton.setTitle(profile.name, for: .normal)

        // Get transcription backend preference from settings
        let defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
        let backendPreference = defaults?.string(forKey: "transcriptionBackend") ?? "apple"
        let parakeetVersion = defaults?.string(forKey: "parakeetModelVersion") ?? "v3"

        // Initialize transcription engine based on user preference
        let engine: TranscriptionEngine
        if backendPreference == "parakeet" {
            let version: ParakeetTranscriptionEngine.ParakeetVersion = parakeetVersion == "v2" ? .v2 : .v3
            // Use preloaded engine if available (much faster!)
            engine = ModelPreloader.shared.getEngine(version: version)
        } else {
            engine = AppleSpeechTranscriptionEngine()
        }
        transcriptionEngine = engine

        // Set up callbacks
        engine.onPartialResult = { [weak self] _ in
            // Partial results shown via waveform animation
            _ = self // Suppress warning about unused self
        }

        engine.onFinalResult = { [weak self] result in
            DispatchQueue.main.async {
                self?.handleTranscriptionComplete(result.text)
            }
        }

        engine.onError = { [weak self] error in
            DispatchQueue.main.async {
                self?.state = .error(error.localizedDescription)
            }
        }

        // Initialize engine
        do {
            try await engine.initialize(language: "en-US")
        } catch {
            throw error
        }

        // Activate audio session
        try audioSessionManager.activate(mode: .recording)

        // Start transcription
        do {
            try await engine.startTranscribing()
        } catch {
            throw error
        }

        // Set audio buffer callback
        audioInputHandler.onAudioBuffer = { [weak self, weak engine] buffer in
            guard let engine = engine else { return }
            Task {
                try? await engine.processAudio(buffer)
            }
            self?.updateWaveformWithAudio(buffer)
        }

        // Start audio input
        do {
            try audioInputHandler.startRecording()
        } catch {
            throw error
        }

        // Reset waveform amplitude
        currentAmplitude = 0.0
        waveformUpdateCount = 0

        // Update state
        state = .recording
        recordingStartTime = Date()
        startTimer()

        // Start waveform animation NOW that recording is actually ready
        startWaveformAnimation()
    }

    /// Stop recording and process
    func stopRecording() async throws {
        guard state == .recording else {
            return
        }

        state = .processing
        stopTimer()
        stopWaveformAnimation()

        // Stop audio input
        audioInputHandler.stopRecording()

        // Finalize transcription
        if let engine = transcriptionEngine {
            do {
                _ = try await engine.stopTranscribing()
                // Note: handleTranscriptionComplete will be called via onFinalResult callback
                // Don't call it here to avoid duplicate insertion
            } catch {
                throw error
            }
        } else {
        }
    }

    // MARK: - Private Methods

    private func updateUIForState() {
        switch state {
        case .idle:
            stopButton.isEnabled = false
            cancelButton.isEnabled = true

        case .recording:
            stopButton.isEnabled = true
            var config = stopButton.configuration
            config?.baseBackgroundColor = currentTheme.stopButtonColor
            stopButton.configuration = config
            cancelButton.isEnabled = true

        case .processing:
            stopButton.isEnabled = false
            cancelButton.isEnabled = false

        case .completed:
            break

        case .error(_):
            stopButton.isEnabled = false
            cancelButton.isEnabled = true
        }
    }

    private func updateThemeColors() {
        // Update waveform colors
        let themeColors = currentTheme.waveformColors
        for (index, waveLayer) in waveformBars.enumerated() {
            if index < themeColors.count {
                waveLayer.strokeColor = themeColors[index].cgColor
            }
        }

        // Update stop button color (if in recording state)
        if case .recording = state {
            var config = stopButton.configuration
            config?.baseBackgroundColor = currentTheme.stopButtonColor
            stopButton.configuration = config
        }
    }

    private func startTimer() {
        elapsedTime = 0
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, let startTime = self.recordingStartTime else { return }
            self.elapsedTime = Date().timeIntervalSince(startTime)
            self.updateTimerLabel()
        }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }

    private func updateTimerLabel() {
        let minutes = Int(elapsedTime) / 60
        let seconds = Int(elapsedTime) % 60
        timerLabel.text = String(format: "%d:%02d", minutes, seconds)
    }


    private func handleTranscriptionComplete(_ text: String) {
        Task { @MainActor in
            // Apply text formatting (async to support AI processing)
            let formattedText = await textFormatter?.format(text) ?? text

            // Save to history
            let profile = activeProfile ?? ProfileManager.shared.getActiveProfile()
            let defaults = UserDefaults(suiteName: SharedConstants.appGroupIdentifier)
            let backend = defaults?.string(forKey: "transcriptionBackend") ?? "apple"

            let historyEntry = TranscriptionHistoryEntry(
                text: formattedText,
                profileName: profile.name,
                profileID: profile.id,
                confidence: nil, // Could be extracted from TranscriptionResult if available
                duration: elapsedTime,
                backend: backend
            )

            HistoryManager.shared.addEntry(historyEntry)

            state = .completed

            // Call completion handler
            onComplete?(formattedText)
        }
    }

    // MARK: - Actions

    @objc private func stopButtonTapped() {
        Task {
            try? await stopRecording()
        }
    }

    @objc private func cancelButtonTapped() {
        stopTimer()
        stopWaveformAnimation()
        audioInputHandler.stopRecording()
        transcriptionEngine?.cancelTranscription()
        onCancel?()
    }

    @objc private func profileButtonTapped() {
        // Show profile selector menu
        showProfileSelector()
    }

    private func showProfileSelector() {
        let profiles = ProfileManager.shared.loadProfiles()
        let activeProfile = ProfileManager.shared.getActiveProfile()

        // Create custom profile selector view for keyboard extension compatibility
        let selectorView = ProfileSelectorView(frame: bounds)
        selectorView.profiles = profiles
        selectorView.activeProfileID = activeProfile.id
        selectorView.theme = currentTheme
        selectorView.onSelect = { [weak self] profile in
            ProfileManager.shared.setActiveProfile(profile)
            self?.profileButton.setTitle(profile.name, for: .normal)
            self?.textFormatter = TextFormatter(profile: profile)
        }
        selectorView.autoresizingMask = [.flexibleWidth, .flexibleHeight]

        addSubview(selectorView)
        selectorView.show()
    }
}

// MARK: - Profile Selector View

/// Custom profile selector for keyboard extensions (UIAlertController not available)
private class ProfileSelectorView: UIView {
    var profiles: [TranscriptionProfile] = []
    var activeProfileID: UUID?
    var onSelect: ((TranscriptionProfile) -> Void)?
    var theme: ColorTheme = .rainbow

    private let containerView = UIView()
    private let tableView = UITableView(frame: .zero, style: .insetGrouped)

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func setupUI() {
        backgroundColor = UIColor.black.withAlphaComponent(0.4)
        alpha = 0

        // Container with rounded corners
        containerView.backgroundColor = .systemBackground
        containerView.layer.cornerRadius = 12
        containerView.clipsToBounds = true
        containerView.translatesAutoresizingMaskIntoConstraints = false
        addSubview(containerView)

        // Table view (no title)
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "cell")
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.isScrollEnabled = true
        tableView.backgroundColor = .clear
        tableView.layer.cornerRadius = 8
        containerView.addSubview(tableView)

        NSLayoutConstraint.activate([
            containerView.centerXAnchor.constraint(equalTo: centerXAnchor),
            containerView.centerYAnchor.constraint(equalTo: centerYAnchor),
            containerView.widthAnchor.constraint(equalTo: widthAnchor, multiplier: 0.8),
            containerView.heightAnchor.constraint(equalToConstant: 280),

            // Table view now fills the container (no title)
            tableView.topAnchor.constraint(equalTo: containerView.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor)
        ])

        // Tap outside to dismiss
        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(backgroundTapped))
        tapGesture.delegate = self
        addGestureRecognizer(tapGesture)
    }

    func show() {
        tableView.reloadData()
        UIView.animate(withDuration: 0.25) {
            self.alpha = 1
        }
    }

    @objc private func backgroundTapped(_ gesture: UITapGestureRecognizer) {
        let location = gesture.location(in: self)
        // Only dismiss if tap is outside the container
        if !containerView.frame.contains(location) {
            dismiss()
        }
    }

    private func dismiss() {
        UIView.animate(withDuration: 0.25, animations: {
            self.alpha = 0
        }) { _ in
            self.removeFromSuperview()
        }
    }
}

extension ProfileSelectorView: UITableViewDataSource, UITableViewDelegate, UIGestureRecognizerDelegate {
    func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        // Allow touches to pass through to table view
        return touch.view == self
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        return profiles.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "cell", for: indexPath)
        let profile = profiles[indexPath.row]

        var config = cell.defaultContentConfiguration()
        config.text = profile.name

        // Show checkmark for active profile with theme color
        if profile.id == activeProfileID {
            cell.accessoryType = .checkmark
            // Use theme color for checkmark (for rainbow, use a nice default gradient color)
            if theme.recordButtonUsesGradient {
                // Use the first color from the gradient (red)
                cell.tintColor = theme.recordButtonIconGradientColors.first ?? .systemBlue
            } else {
                cell.tintColor = theme.recordButtonIconColor
            }
        } else {
            cell.accessoryType = .none
        }

        cell.contentConfiguration = config
        cell.backgroundColor = .systemBackground
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let profile = profiles[indexPath.row]
        onSelect?(profile)
        dismiss()
    }

    // MARK: - Swipe to Delete

    func tableView(_ tableView: UITableView, canEditRowAt indexPath: IndexPath) -> Bool {
        let profile = profiles[indexPath.row]
        // Cannot delete the default profile
        return profile.id != TranscriptionProfile.default.id
    }

    func tableView(_ tableView: UITableView, commit editingStyle: UITableViewCell.EditingStyle, forRowAt indexPath: IndexPath) {
        if editingStyle == .delete {
            let profile = profiles[indexPath.row]

            // Delete from ProfileManager
            ProfileManager.shared.deleteProfile(profile)

            // Remove from local array
            profiles.remove(at: indexPath.row)

            // Animate deletion
            tableView.deleteRows(at: [indexPath], with: .fade)

            // If we deleted the active profile, update the active profile ID
            if profile.id == activeProfileID {
                // Select the default profile
                activeProfileID = TranscriptionProfile.default.id
            }
        }
    }

    func tableView(_ tableView: UITableView, trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath) -> UISwipeActionsConfiguration? {
        let profile = profiles[indexPath.row]

        // Cannot delete the default profile
        guard profile.id != TranscriptionProfile.default.id else {
            return nil
        }

        // Delete action with theme color
        let deleteAction = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, completionHandler in
            guard let self = self else {
                completionHandler(false)
                return
            }

            // Delete from ProfileManager
            ProfileManager.shared.deleteProfile(profile)

            // Remove from local array
            self.profiles.remove(at: indexPath.row)

            // Animate deletion
            tableView.deleteRows(at: [indexPath], with: .fade)

            // If we deleted the active profile, update the active profile ID
            if profile.id == self.activeProfileID {
                // Select the default profile
                self.activeProfileID = TranscriptionProfile.default.id
            }

            completionHandler(true)
        }

        // Use theme color for delete button
        if theme.recordButtonUsesGradient {
            deleteAction.backgroundColor = theme.recordButtonIconGradientColors.first ?? .systemRed
        } else {
            deleteAction.backgroundColor = theme.recordButtonIconColor
        }

        return UISwipeActionsConfiguration(actions: [deleteAction])
    }
}
