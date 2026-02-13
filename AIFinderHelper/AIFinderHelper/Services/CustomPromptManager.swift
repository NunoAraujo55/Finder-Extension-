import Foundation

/// Manages CRUD operations for custom prompts.
/// Persists to shared UserDefaults so the Finder extension can read them.
final class CustomPromptManager: ObservableObject {
    static let shared = CustomPromptManager()

    private static let storageKey = "customPrompts"

    @Published var prompts: [CustomPrompt] {
        didSet { save() }
    }

    private init() {
        if let data = UserDefaults.shared.data(forKey: Self.storageKey),
           let decoded = try? JSONDecoder().decode([CustomPrompt].self, from: data) {
            self.prompts = decoded
        } else {
            self.prompts = []
        }
    }

    // MARK: - CRUD

    func add(_ prompt: CustomPrompt) {
        prompts.append(prompt)
    }

    func update(_ prompt: CustomPrompt) {
        if let index = prompts.firstIndex(where: { $0.id == prompt.id }) {
            prompts[index] = prompt
        }
    }

    func delete(_ prompt: CustomPrompt) {
        prompts.removeAll { $0.id == prompt.id }
    }

    func delete(at offsets: IndexSet) {
        let indices = offsets.sorted(by: >)
        for index in indices {
            prompts.remove(at: index)
        }
    }

    func prompt(byID id: UUID) -> CustomPrompt? {
        prompts.first { $0.id == id }
    }

    // MARK: - Persistence

    private func save() {
        if let data = try? JSONEncoder().encode(prompts) {
            UserDefaults.shared.set(data, forKey: Self.storageKey)
        }
    }
}
