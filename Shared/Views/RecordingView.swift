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

    // UI Components
    private let pulseView: UIView = {
        let view = UIView()
        view.backgroundColor = .systemRed
        view.layer.cornerRadius = 50
        view.translatesAutoresizingMaskIntoConstraints = false
        return view
    }()

    private let timerLabel: UILabel = {
        let label = UILabel()
        label.font = .monospacedSystemFont(ofSize: 48, weight: .medium)
        label.textAlignment = .center
        label.textColor = .label
        label.text = "0:00"
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let profileButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Default Profile", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let stopButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Stop", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 18, weight: .semibold)
        button.backgroundColor = .systemRed
        button.setTitleColor(.white, for: .normal)
        button.layer.cornerRadius = 25
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let cancelButton: UIButton = {
        let button = UIButton(type: .system)
        button.setTitle("Cancel", for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        button.translatesAutoresizingMaskIntoConstraints = false
        return button
    }()

    private let statusLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14)
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.text = "Ready to record"
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    // MARK: - Initialization

    override init(frame: CGRect) {
        super.init(frame: frame)
        setupUI()
        setupActions()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        timer?.invalidate()
    }

    // MARK: - UI Setup

    private func setupUI() {
        backgroundColor = .systemBackground

        addSubview(pulseView)
        addSubview(timerLabel)
        addSubview(profileButton)
        addSubview(stopButton)
        addSubview(cancelButton)
        addSubview(statusLabel)

        NSLayoutConstraint.activate([
            // Pulse view (center, circular)
            pulseView.centerXAnchor.constraint(equalTo: centerXAnchor),
            pulseView.centerYAnchor.constraint(equalTo: centerYAnchor, constant: -40),
            pulseView.widthAnchor.constraint(equalToConstant: 100),
            pulseView.heightAnchor.constraint(equalToConstant: 100),

            // Timer below pulse
            timerLabel.topAnchor.constraint(equalTo: pulseView.bottomAnchor, constant: 30),
            timerLabel.centerXAnchor.constraint(equalTo: centerXAnchor),

            // Status label
            statusLabel.topAnchor.constraint(equalTo: timerLabel.bottomAnchor, constant: 12),
            statusLabel.centerXAnchor.constraint(equalTo: centerXAnchor),

            // Profile button at top
            profileButton.topAnchor.constraint(equalTo: safeAreaLayoutGuide.topAnchor, constant: 20),
            profileButton.centerXAnchor.constraint(equalTo: centerXAnchor),

            // Stop button at bottom
            stopButton.bottomAnchor.constraint(equalTo: safeAreaLayoutGuide.bottomAnchor, constant: -80),
            stopButton.centerXAnchor.constraint(equalTo: centerXAnchor),
            stopButton.widthAnchor.constraint(equalToConstant: 200),
            stopButton.heightAnchor.constraint(equalToConstant: 50),

            // Cancel button below stop
            cancelButton.topAnchor.constraint(equalTo: stopButton.bottomAnchor, constant: 12),
            cancelButton.centerXAnchor.constraint(equalTo: centerXAnchor)
        ])
    }

    private func setupActions() {
        stopButton.addTarget(self, action: #selector(stopButtonTapped), for: .touchUpInside)
        cancelButton.addTarget(self, action: #selector(cancelButtonTapped), for: .touchUpInside)
        profileButton.addTarget(self, action: #selector(profileButtonTapped), for: .touchUpInside)
    }

    // MARK: - Public Methods

    /// Start recording
    func startRecording() async throws {
        // Check microphone permission
        guard audioSessionManager.hasMicrophonePermission() else {
            throw TranscriptionError.permissionDenied
        }

        // Load active profile
        let profile = ProfileManager.shared.getActiveProfile()
        textFormatter = TextFormatter(profile: profile)
        profileButton.setTitle(profile.name, for: .normal)

        // Initialize transcription engine (using Apple Speech for now)
        let engine = AppleSpeechTranscriptionEngine()
        transcriptionEngine = engine

        // Set up callbacks
        engine.onPartialResult = { [weak self] result in
            DispatchQueue.main.async {
                self?.statusLabel.text = result.text
            }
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
        try await engine.initialize(language: "en-US")

        // Activate audio session
        try audioSessionManager.activate(mode: .recording)

        // Start transcription
        try await engine.startTranscribing()

        // Set audio buffer callback
        audioInputHandler.onAudioBuffer = { [weak self, weak engine] buffer in
            guard let engine = engine else { return }
            Task {
                try? await engine.processAudio(buffer)
            }
            self?.updatePulseAnimation(with: buffer)
        }

        // Start audio input
        try audioInputHandler.startRecording()

        // Update state
        state = .recording
        recordingStartTime = Date()
        startTimer()
    }

    /// Stop recording and process
    func stopRecording() async throws {
        guard state == .recording else { return }

        state = .processing
        statusLabel.text = "Processing..."
        stopTimer()

        // Stop audio input
        audioInputHandler.stopRecording()

        // Finalize transcription
        if let engine = transcriptionEngine {
            let result = try await engine.stopTranscribing()
            handleTranscriptionComplete(result.text)
        }
    }

    // MARK: - Private Methods

    private func updateUIForState() {
        switch state {
        case .idle:
            statusLabel.text = "Ready to record"
            stopButton.isEnabled = false
            cancelButton.isEnabled = true

        case .recording:
            statusLabel.text = "Recording..."
            stopButton.isEnabled = true
            stopButton.backgroundColor = .systemRed
            cancelButton.isEnabled = true
            startPulseAnimation()

        case .processing:
            statusLabel.text = "Processing..."
            stopButton.isEnabled = false
            cancelButton.isEnabled = false
            stopPulseAnimation()

        case .completed:
            statusLabel.text = "Complete"
            stopPulseAnimation()

        case .error(let message):
            statusLabel.text = "Error: \(message)"
            stopButton.isEnabled = false
            cancelButton.isEnabled = true
            stopPulseAnimation()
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

    private func startPulseAnimation() {
        pulseView.alpha = 1.0

        UIView.animate(withDuration: 0.8, delay: 0, options: [.repeat, .autoreverse, .curveEaseInOut]) {
            self.pulseView.transform = CGAffineTransform(scaleX: 1.2, y: 1.2)
            self.pulseView.alpha = 0.6
        }
    }

    private func stopPulseAnimation() {
        pulseView.layer.removeAllAnimations()
        UIView.animate(withDuration: 0.3) {
            self.pulseView.transform = .identity
            self.pulseView.alpha = 1.0
        }
    }

    private func updatePulseAnimation(with buffer: AVAudioPCMBuffer) {
        // Calculate RMS amplitude for pulse size
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = Int(buffer.frameLength)

        var sum: Float = 0
        for i in 0..<frameLength {
            sum += channelData[i] * channelData[i]
        }
        let rms = sqrt(sum / Float(frameLength))

        // Scale pulse based on amplitude (0.8 to 1.4)
        let scale = 0.8 + CGFloat(min(rms * 10, 0.6))

        DispatchQueue.main.async {
            UIView.animate(withDuration: 0.1) {
                self.pulseView.transform = CGAffineTransform(scaleX: scale, y: scale)
            }
        }
    }

    private func handleTranscriptionComplete(_ text: String) {
        // Apply text formatting
        let formattedText = textFormatter?.format(text) ?? text

        state = .completed

        // Call completion handler
        onComplete?(formattedText)
    }

    // MARK: - Actions

    @objc private func stopButtonTapped() {
        Task {
            try? await stopRecording()
        }
    }

    @objc private func cancelButtonTapped() {
        stopTimer()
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

        let alert = UIAlertController(title: "Select Profile", message: nil, preferredStyle: .actionSheet)

        for profile in profiles {
            let action = UIAlertAction(title: profile.name, style: .default) { [weak self] _ in
                ProfileManager.shared.setActiveProfile(profile)
                self?.profileButton.setTitle(profile.name, for: .normal)
                self?.textFormatter = TextFormatter(profile: profile)
            }

            // Checkmark for active profile
            if profile.id == activeProfile.id {
                action.setValue(true, forKey: "checked")
            }

            alert.addAction(action)
        }

        alert.addAction(UIAlertAction(title: "Cancel", style: .cancel))

        // Present from nearest view controller
        if let viewController = self.window?.rootViewController {
            viewController.present(alert, animated: true)
        }
    }
}
