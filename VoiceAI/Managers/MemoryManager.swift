import Foundation

// Handles reading and writing MemoryEntry objects to local storage.
// Uses JSON stored in the app's Documents directory.
final class MemoryManager: ObservableObject {
    @Published private(set) var entries: [MemoryEntry] = []

    private let storageURL: URL

    init() {
        let documents = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        storageURL = documents.appendingPathComponent("voice_ai_memory.json")
        load()
    }

    // MARK: - Public API

    func save(key: String, value: String) {
        let normalizedKey = key.lowercased().trimmingCharacters(in: .whitespaces)
        if let index = entries.firstIndex(where: { $0.key == normalizedKey }) {
            entries[index].value = value
            entries[index].updatedAt = Date()
        } else {
            entries.append(MemoryEntry(key: normalizedKey, value: value))
        }
        persist()
    }

    func recall(key: String) -> String? {
        let normalizedKey = key.lowercased().trimmingCharacters(in: .whitespaces)
        // Exact match first
        if let entry = entries.first(where: { $0.key == normalizedKey }) {
            return entry.value
        }
        // Partial match fallback
        if let entry = entries.first(where: { $0.key.contains(normalizedKey) || normalizedKey.contains($0.key) }) {
            return entry.value
        }
        return nil
    }

    func delete(key: String) {
        let normalizedKey = key.lowercased().trimmingCharacters(in: .whitespaces)
        entries.removeAll { $0.key == normalizedKey }
        persist()
    }

    func allMemoriesAsContext() -> String {
        guard !entries.isEmpty else { return "No memories stored yet." }
        return entries.map { "- \($0.key): \($0.value)" }.joined(separator: "\n")
    }

    // MARK: - Persistence

    private func load() {
        guard FileManager.default.fileExists(atPath: storageURL.path) else { return }
        do {
            let data = try Data(contentsOf: storageURL)
            entries = try JSONDecoder().decode([MemoryEntry].self, from: data)
        } catch {
            print("[MemoryManager] Failed to load: \(error)")
        }
    }

    private func persist() {
        do {
            let data = try JSONEncoder().encode(entries)
            try data.write(to: storageURL, options: .atomic)
        } catch {
            print("[MemoryManager] Failed to persist: \(error)")
        }
    }
}
