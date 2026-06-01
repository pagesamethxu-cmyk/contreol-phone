import Foundation

// A single piece of information the AI remembers about the user.
struct MemoryEntry: Identifiable, Codable, Equatable {
    let id: UUID
    var key: String       // e.g. "exam date", "name", "favorite app"
    var value: String     // e.g. "June 10", "Sa Meth", "YouTube"
    var createdAt: Date
    var updatedAt: Date

    init(id: UUID = UUID(), key: String, value: String) {
        self.id = id
        self.key = key
        self.value = value
        self.createdAt = Date()
        self.updatedAt = Date()
    }
}
