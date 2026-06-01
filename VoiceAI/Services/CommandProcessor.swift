import Foundation

// Receives a parsed Intent and executes the correct action:
// opening an app, reading/writing memory, setting a reminder, or answering a question.
final class CommandProcessor {
    private let memoryManager: MemoryManager
    private let reminderService = ReminderService()

    init(memoryManager: MemoryManager) {
        self.memoryManager = memoryManager
    }

    // Returns the final spoken response string after executing the intent.
    func execute(_ intent: Intent, completion: @escaping (String) -> Void) {
        switch intent.type {

        case .appCommand:
            guard let appName = intent.appTarget else {
                completion("I'm not sure which app you want to open.")
                return
            }
            let result = AppLauncher.open(appName: appName)
            completion(result.message)

        case .memoryWrite:
            guard let key = intent.memoryKey, let value = intent.memoryValue else {
                completion("I couldn't understand what you want me to remember.")
                return
            }
            memoryManager.save(key: key, value: value)
            completion(intent.response)

        case .memoryRead:
            if let key = intent.memoryKey, let stored = memoryManager.recall(key: key) {
                completion("I have \(key) saved as: \(stored).")
            } else {
                completion(intent.response)
            }

        case .reminder:
            guard let title = intent.reminderTitle else {
                completion("I couldn't understand what to set a reminder for.")
                return
            }
            reminderService.createReminder(title: title, dateString: intent.reminderDate) { success, message in
                completion(message)
            }

        case .systemQuery:
            // For time and date the AI brain already computes this; just speak the response.
            // If the intent says "systemQuery" for time, we can inject the real device time.
            var response = intent.response
            if let query = intent.query?.lowercased(),
               query.contains("time") || query.contains("what time") {
                let formatter = DateFormatter()
                formatter.timeStyle = .short
                response = "The time is \(formatter.string(from: Date()))."
            } else if let query = intent.query?.lowercased(),
                      query.contains("date") || query.contains("today") {
                let formatter = DateFormatter()
                formatter.dateStyle = .long
                response = "Today is \(formatter.string(from: Date()))."
            }
            completion(response)

        case .unknown:
            completion(intent.response)
        }
    }
}
