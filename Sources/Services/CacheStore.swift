import Foundation

struct CachedPayload: Codable {
    let fetchedAt: Date
    let dayKey: String
    let games: [Game]
}

enum CacheStore {
    static func save(games: [Game], dayKey: String) {
        guard let fileURL = cacheFileURL(), !games.isEmpty else { return }
        let payload = CachedPayload(fetchedAt: Date(), dayKey: dayKey, games: games)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(payload) else { return }
        try? FileManager.default.createDirectory(
            at: fileURL.deletingLastPathComponent(),
            withIntermediateDirectories: true
        )
        try? data.write(to: fileURL, options: .atomic)
    }

    static func load(dayKey: String) -> CachedPayload? {
        guard let fileURL = cacheFileURL(),
              let data = try? Data(contentsOf: fileURL) else {
            return nil
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let payload = try? decoder.decode(CachedPayload.self, from: data),
              payload.dayKey == dayKey else {
            return nil
        }
        return payload
    }

    static func isStale(_ payload: CachedPayload, now: Date = Date()) -> Bool {
        now.timeIntervalSince(payload.fetchedAt) > Constants.staleCacheSeconds
    }

    private static func cacheFileURL() -> URL? {
        let home = FileManager.default.homeDirectoryForCurrentUser
        let directory = home.appendingPathComponent("Library/Application Support/NBAScoreboard", isDirectory: true)
        return directory.appendingPathComponent(Constants.cacheFileName)
    }
}
