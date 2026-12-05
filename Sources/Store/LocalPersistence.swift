import Foundation

struct PersistedAppState: Codable {
    var agents: [Agent]
    var models: [OpenRouterModel]
    var topics: [TopicItem]
    var memories: [MemoryItem]
    var routines: [RoutineItem]
    var workflows: [WorkflowItem]
    var defaultModelId: String
    var currentMonthlySpendUSD: Double
    var monthlyLimitEnabled: Bool
    var monthlyLimitUSD: Double
    var inputTokensCount: Int
    var outputTokensCount: Int
    var dailySpend: [DailySpendEntry]
}

enum LocalPersistence {
    private static let fileName = "openbots_state_v2.json"

    private static var storageURL: URL? {
        guard let appSupport = FileManager.default.urls(
            for: .applicationSupportDirectory,
            in: .userDomainMask
        ).first else {
            return nil
        }
        let dir = appSupport.appendingPathComponent("OpenBots", isDirectory: true)
        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }
        return dir.appendingPathComponent(fileName)
    }

    static func load() -> PersistedAppState? {
        guard let url = storageURL,
              FileManager.default.fileExists(atPath: url.path),
              let data = try? Data(contentsOf: url) else {
            return nil
        }
        return try? JSONDecoder().decode(PersistedAppState.self, from: data)
    }

    static func save(_ state: PersistedAppState) {
        guard let url = storageURL else { return }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted]
        guard let data = try? encoder.encode(state) else { return }
        try? data.write(to: url, options: .atomic)
    }
}
