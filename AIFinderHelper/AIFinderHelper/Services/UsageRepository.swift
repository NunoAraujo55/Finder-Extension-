import Foundation

// MARK: - Protocol (ISP)

/// Focused protocol for usage stats management
protocol UsageTracking {
    var usageStats: UsageStats { get }
    func recordResult(_ result: ProcessingResult)
}

// MARK: - Implementation (SRP: only usage data persistence)

final class UsageRepository: ObservableObject, UsageTracking {
    static let shared = UsageRepository()

    @Published private(set) var usageStats: UsageStats

    private init() {
        self.usageStats = Self.load()
    }

    func recordResult(_ result: ProcessingResult) {
        usageStats.add(result)
        save()
    }

    // MARK: - Persistence

    private func save() {
        guard let data = try? JSONEncoder().encode(usageStats) else { return }
        UserDefaults.shared.set(data, forKey: "usageStats")
    }

    private static func load() -> UsageStats {
        guard let data = UserDefaults.shared.data(forKey: "usageStats"),
              let stats = try? JSONDecoder().decode(UsageStats.self, from: data) else {
            return UsageStats()
        }
        return stats
    }
}
