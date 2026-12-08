import Foundation

enum StandingsCache {
    static func save(_ result: StandingsResult) {
        guard !result.isEmpty, let fileURL = cacheFileURL() else { return }
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(result) else { return }
        try? FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? data.write(to: fileURL, options: .atomic)
    }

    static func load() -> StandingsResult? {
        guard let fileURL = cacheFileURL(),
              let data = try? Data(contentsOf: fileURL) else { return nil }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try? decoder.decode(StandingsResult.self, from: data)
    }

    private static func cacheFileURL() -> URL? {
        let directory = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Library/Application Support/NBAScoreboard", isDirectory: true)
        return directory.appendingPathComponent(Constants.standingsCacheFileName)
    }
}
