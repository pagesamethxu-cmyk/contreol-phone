import SwiftUI

struct MemoryView: View {
    @ObservedObject var memoryManager: MemoryManager
    @Environment(\.dismiss) private var dismiss

    @State private var showAddSheet = false
    @State private var newKey = ""
    @State private var newValue = ""

    var body: some View {
        NavigationStack {
            Group {
                if memoryManager.entries.isEmpty {
                    VStack(spacing: 10) {
                        Spacer()
                        Text("No memories stored yet.")
                            .foregroundColor(.secondary)
                        Text("Say: \"Remember my name is Sa Meth\"")
                            .font(.caption)
                            .foregroundColor(Color(.tertiaryLabel))
                        Spacer()
                    }
                } else {
                    List {
                        ForEach(memoryManager.entries) { entry in
                            VStack(alignment: .leading, spacing: 4) {
                                Text(entry.key.capitalized)
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundColor(.secondary)
                                Text(entry.value)
                                    .font(.system(size: 16))
                            }
                            .padding(.vertical, 4)
                        }
                        .onDelete { indexSet in
                            indexSet.forEach { i in
                                let entry = memoryManager.entries[i]
                                memoryManager.delete(key: entry.key)
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Memory")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Done") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        newKey = ""
                        newValue = ""
                        showAddSheet = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                addMemorySheet
            }
        }
    }

    private var addMemorySheet: some View {
        NavigationStack {
            Form {
                Section("Key") {
                    TextField("e.g. exam date", text: $newKey)
                }
                Section("Value") {
                    TextField("e.g. June 10", text: $newValue)
                }
            }
            .navigationTitle("Add Memory")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { showAddSheet = false }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        if !newKey.isEmpty && !newValue.isEmpty {
                            memoryManager.save(key: newKey, value: newValue)
                            showAddSheet = false
                        }
                    }
                    .disabled(newKey.isEmpty || newValue.isEmpty)
                }
            }
        }
    }
}
