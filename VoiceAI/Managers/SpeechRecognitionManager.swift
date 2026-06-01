import Foundation
import Speech
import AVFoundation

// Manages the microphone and Apple Speech framework.
// Converts spoken audio to a text string in real time.
final class SpeechRecognitionManager: NSObject, ObservableObject {
    @Published var isListening = false
    @Published var transcribedText = ""
    @Published var errorMessage: String?

    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()

    // Callback fires once the user stops speaking and a final result is ready.
    var onFinalTranscription: ((String) -> Void)?

    // MARK: - Permissions

    func requestPermissions() {
        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            DispatchQueue.main.async {
                switch authStatus {
                case .authorized:
                    AVAudioSession.sharedInstance().requestRecordPermission { granted in
                        if !granted {
                            self?.errorMessage = "Microphone access is required."
                        }
                    }
                default:
                    self?.errorMessage = "Speech recognition permission was denied."
                }
            }
        }
    }

    // MARK: - Recording Control

    func startListening() {
        guard !isListening else { return }
        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            errorMessage = "Speech recognizer is not available."
            return
        }

        do {
            try startAudioSession()
            try startRecognition()
            isListening = true
            transcribedText = ""
        } catch {
            errorMessage = "Could not start listening: \(error.localizedDescription)"
        }
    }

    func stopListening() {
        guard isListening else { return }
        audioEngine.stop()
        recognitionRequest?.endAudio()
        isListening = false
    }

    // MARK: - Private Setup

    private func startAudioSession() throws {
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)
    }

    private func startRecognition() throws {
        recognitionTask?.cancel()
        recognitionTask = nil

        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            throw NSError(domain: "SpeechManager", code: 1, userInfo: [NSLocalizedDescriptionKey: "Could not create request"])
        }
        recognitionRequest.shouldReportPartialResults = true

        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)

        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] buffer, _ in
            self?.recognitionRequest?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()

        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }

            if let result = result {
                DispatchQueue.main.async {
                    self.transcribedText = result.bestTranscription.formattedString
                }
                if result.isFinal {
                    let finalText = result.bestTranscription.formattedString
                    DispatchQueue.main.async {
                        self.onFinalTranscription?(finalText)
                        self.stopListening()
                    }
                }
            }

            if let error = error {
                DispatchQueue.main.async {
                    self.errorMessage = error.localizedDescription
                    self.stopListening()
                }
            }
        }
    }
}
