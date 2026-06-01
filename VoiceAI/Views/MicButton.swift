import SwiftUI

struct MicButton: View {
    let isListening: Bool
    let action: () -> Void

    @State private var pulse = false

    var body: some View {
        Button(action: action) {
            ZStack {
                if isListening {
                    Circle()
                        .fill(Color.red.opacity(0.25))
                        .frame(width: 52, height: 52)
                        .scaleEffect(pulse ? 1.3 : 1.0)
                        .animation(.easeInOut(duration: 0.8).repeatForever(autoreverses: true), value: pulse)
                }
                Circle()
                    .fill(isListening ? Color.red : Color.accentColor)
                    .frame(width: 44, height: 44)

                Image(systemName: isListening ? "stop.fill" : "mic.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundColor(.white)
            }
        }
        .buttonStyle(.plain)
        .onAppear { pulse = isListening }
        .onChange(of: isListening) { listening in
            pulse = listening
        }
    }
}
