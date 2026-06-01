import SwiftUI

struct ContentView: View {
    @StateObject private var coordinator = VoiceAICoordinator()
    @State private var showMemory = false
    @State private var textInput = ""

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                conversationList
                Divider()
                inputBar
            }
            .navigationTitle("Voice AI")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Memory") { showMemory = true }
                        .font(.system(size: 15))
                }
            }
            .sheet(isPresented: $showMemory) {
                MemoryView(memoryManager: coordinator.memoryManager)
            }
            .onAppear {
                coordinator.requestPermissions()
            }
        }
    }

    // MARK: - Subviews

    private var conversationList: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    if coordinator.conversation.isEmpty {
                        emptyState
                    }
                    ForEach(coordinator.conversation) { message in
                        MessageBubble(message: message)
                            .id(message.id)
                    }
                    if coordinator.isProcessing {
                        thinkingIndicator
                    }
                    if let error = coordinator.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                            .padding(.horizontal)
                    }
                }
                .padding(.vertical, 16)
                .padding(.horizontal, 12)
            }
            .onChange(of: coordinator.conversation.count) { _ in
                if let last = coordinator.conversation.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
        }
    }

    private var emptyState: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 60)
            Text("Tap the mic and speak a command.")
                .font(.system(size: 16))
                .foregroundColor(.secondary)
            Text("Try: \"Open YouTube\" or \"Remember my exam is June 10\"")
                .font(.system(size: 13))
                .foregroundColor(Color(.tertiaryLabel))
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 32)
    }

    private var thinkingIndicator: some View {
        HStack(spacing: 6) {
            ForEach(0..<3) { i in
                Circle()
                    .frame(width: 7, height: 7)
                    .foregroundColor(.secondary)
                    .opacity(0.6)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(Color(.systemGray6))
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 4)
    }

    private var inputBar: some View {
        VStack(spacing: 0) {
            HStack(spacing: 12) {
                // Text input field for typing commands
                TextField("Type a command...", text: $textInput)
                    .textFieldStyle(.roundedBorder)
                    .submitLabel(.send)
                    .onSubmit {
                        let text = textInput
                        textInput = ""
                        coordinator.sendText(text)
                    }

                // Send button for text input
                Button {
                    let text = textInput
                    textInput = ""
                    coordinator.sendText(text)
                } label: {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 28))
                        .foregroundColor(textInput.isEmpty ? .secondary : .accentColor)
                }
                .disabled(textInput.isEmpty)

                // Microphone button
                MicButton(isListening: coordinator.isListening) {
                    coordinator.toggleListening()
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)

            // Live transcript while the user is speaking
            if coordinator.isListening && !coordinator.currentTranscript.isEmpty {
                Text(coordinator.currentTranscript)
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.bottom, 8)
            }
        }
        .background(Color(.systemBackground))
    }
}
