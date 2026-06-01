import Foundation
import Combine

// The central coordinator.
// Owns all services and drives the full pipeline:
// Voice Input -> AI Brain -> Command Processor -> Voice Output
@MainActor
final class VoiceAICoordinator: ObservableObject {
    @Published var isListening = false
    @Published var isProcessing = false
    @Published var isSpeaking = false
    @Published var currentTranscript = ""
    @Published var conversation: [ConversationMessage] = []
    @Published var errorMessage: String?

    let memoryManager = MemoryManager()

    private let speechInput = SpeechRecognitionManager()
    private let speechOutput = SpeechOutputManager()
    private let aiBrain = AIBrainService()
    private lazy var commandProcessor = CommandProcessor(memoryManager: memoryManager)

    private var cancellables = Set<AnyCancellable>()

    init() {
        bindSpeechInput()
    }

    // MARK: - Public Controls

    func requestPermissions() {
        speechInput.requestPermissions()
    }

    func startListening() {
        errorMessage = nil
        speechOutput.stop()  // Stop AI from speaking if the user interrupts
        speechInput.startListening()
        isListening = true
    }

    func stopListening() {
        speechInput.stopListening()
        isListening = false
    }

    func toggleListening() {
        if isListening { stopListening() } else { startListening() }
    }

    // MARK: - Text Input (for testing without voice)

    func sendText(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        currentTranscript = text
        processTranscription(text)
    }

    // MARK: - Pipeline

    private func bindSpeechInput() {
        speechInput.$transcribedText
            .receive(on: RunLoop.main)
            .assign(to: &$currentTranscript)

        speechInput.$isListening
            .receive(on: RunLoop.main)
            .assign(to: &$isListening)

        speechInput.onFinalTranscription = { [weak self] text in
            Task { @MainActor in
                self?.processTranscription(text)
            }
        }
    }

    private func processTranscription(_ text: String) {
        guard !text.trimmingCharacters(in: .whitespaces).isEmpty else { return }

        // Add the user message to conversation history.
        let userMessage = ConversationMessage(role: .user, content: text)
        conversation.append(userMessage)
        currentTranscript = ""
        isProcessing = true

        Task {
            do {
                let memoryContext = memoryManager.allMemoriesAsContext()
                let intent = try await aiBrain.processCommand(text, memoryContext: memoryContext)

                commandProcessor.execute(intent) { [weak self] spokenResponse in
                    Task { @MainActor [weak self] in
                        guard let self = self else { return }
                        self.isProcessing = false

                        // Add AI response to conversation history.
                        let aiMessage = ConversationMessage(role: .assistant, content: spokenResponse)
                        self.conversation.append(aiMessage)

                        // Speak the response aloud.
                        self.speechOutput.speak(spokenResponse)
                        self.isSpeaking = self.speechOutput.isSpeaking
                    }
                }
            } catch {
                isProcessing = false
                errorMessage = error.localizedDescription
                let errorResponse = "Something went wrong. Please try again."
                conversation.append(ConversationMessage(role: .assistant, content: errorResponse))
                speechOutput.speak(errorResponse)
            }
        }
    }
}
