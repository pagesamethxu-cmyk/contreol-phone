import Foundation

// The type of action the AI decides to take after understanding a voice command.
enum IntentType: String, Codable {
    case appCommand      // Open an app
    case memoryWrite     // Save or update a memory
    case memoryRead      // Query stored memory
    case systemQuery     // Time, date, general question
    case reminder        // Create an iOS reminder or calendar event
    case unknown         // Fallback - AI answers conversationally
}

// The fully parsed intent returned by the AI brain.
struct Intent: Codable {
    let type: IntentType
    let appTarget: String?       // "youtube", "telegram", "settings" etc.
    let memoryKey: String?       // The key to save or look up
    let memoryValue: String?     // The value to save
    let query: String?           // Original question for conversational fallback
    let reminderTitle: String?   // Title for a reminder
    let reminderDate: String?    // Natural language date string for reminder
    let response: String         // What the AI should say back to the user
}
