import Foundation

struct FetchResult {
    let games: [Game]
    let source: DataSource
    let dayKey: String
    let fetchedAt: Date
    let isStale: Bool
    let errorMessage: String?
}

enum ScoreService {
    static func fetch(now: Date = Date()) async -> FetchResult {
        await fetch(window: DateWindow.compute(now: now))
    }

    /// Fetch for an explicit Beijing-day window (used by --date debug commands).
    static func fetch(window: DateWindow) async -> FetchResult {
        let espn = await ESPNClient.fetch(keys: window.keys)

        var games = DateWindow.filter(espn.games, dayKey: window.dayKey)
        if !games.isEmpty {
            games = DateWindow.sortedForDisplay(games)
            CacheStore.save(games: games, dayKey: window.dayKey)
            return FetchResult(
                games: games,
                source: .espn,
                dayKey: window.dayKey,
                fetchedAt: Date(),
                isStale: false,
                errorMessage: nil
            )
        }

        let fetchedFallback = await Live8Fallback.fetch(now: window.dayStart)
        let fallbackGames = DateWindow.sortedForDisplay(
            DateWindow.filter(fetchedFallback, dayKey: window.dayKey)
        )
        if !fallbackGames.isEmpty {
            CacheStore.save(games: fallbackGames, dayKey: window.dayKey)
            return FetchResult(
                games: fallbackGames,
                source: .live8,
                dayKey: window.dayKey,
                fetchedAt: Date(),
                isStale: false,
                errorMessage: espn.errors.first
            )
        }

        if let cached = CacheStore.load(dayKey: window.dayKey) {
            return FetchResult(
                games: cached.games,
                source: .cache,
                dayKey: window.dayKey,
                fetchedAt: cached.fetchedAt,
                isStale: CacheStore.isStale(cached),
                errorMessage: espn.errors.first
            )
        }

        let message = espn.succeededKeys == 0 ? (espn.errors.first ?? "ESPN 请求失败") : nil
        return FetchResult(
            games: [],
            source: .espn,
            dayKey: window.dayKey,
            fetchedAt: Date(),
            isStale: false,
            errorMessage: message
        )
    }
}
