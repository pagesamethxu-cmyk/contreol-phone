import Foundation
import EventKit

// Creates reminders in the iOS Reminders app using EventKit.
final class ReminderService {
    private let store = EKEventStore()

    // Request permission then create the reminder.
    func createReminder(title: String, dateString: String?, completion: @escaping (Bool, String) -> Void) {
        store.requestAccess(to: .reminder) { [weak self] granted, error in
            guard let self = self, granted else {
                DispatchQueue.main.async {
                    completion(false, "Reminder access was denied. Please enable it in Settings.")
                }
                return
            }

            let reminder = EKReminder(eventStore: self.store)
            reminder.title = title
            reminder.calendar = self.store.defaultCalendarForNewReminders()

            if let dateString = dateString,
               let date = self.parseDate(from: dateString) {
                let alarm = EKAlarm(absoluteDate: date)
                reminder.addAlarm(alarm)
                reminder.dueDateComponents = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            }

            do {
                try self.store.save(reminder, commit: true)
                DispatchQueue.main.async {
                    completion(true, "Reminder set: \(title).")
                }
            } catch {
                DispatchQueue.main.async {
                    completion(false, "Failed to save reminder: \(error.localizedDescription)")
                }
            }
        }
    }

    // Very basic natural language date parsing.
    // For production, use NSDataDetector or a dedicated library like Chronos.
    private func parseDate(from string: String) -> Date? {
        let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.date.rawValue)
        let range = NSRange(string.startIndex..., in: string)
        let matches = detector?.matches(in: string, options: [], range: range)
        return matches?.first?.date
    }
}
