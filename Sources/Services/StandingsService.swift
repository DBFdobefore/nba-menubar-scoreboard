import Foundation

enum StandingsService {
    /// 直播吧数据页 `https://data.zhibo8.cc/pc_main_data/` 的排名标签实际读取
    /// stats.qiumibao.com 的公开 JSON。这里直接请求同一份数据，避免解析前端页面。
    static func fetch(seasonYear: Int? = nil, now: Date = Date()) async -> StandingsResult {
        let year = seasonYear ?? currentSeasonYear(now: now)
        let season = seasonLabel(year)
        var lastError: String?

        if let groups = await fetchIndex(year: year) {
            let result = StandingsResult(
                groups: groups,
                season: season,
                fetchedAt: Date(),
                sourceLabel: "直播吧数据",
                isStale: false,
                errorMessage: nil
            )
            StandingsCache.save(result)
            return result
        }
        lastError = "排名接口暂时不可用"

        if seasonYear == nil, let groups = await fetchFallback() {
            let result = StandingsResult(
                groups: groups,
                season: season,
                fetchedAt: Date(),
                sourceLabel: "直播吧数据",
                isStale: false,
                errorMessage: nil
            )
            StandingsCache.save(result)
            return result
        }

        if let cached = StandingsCache.load(), !cached.isEmpty {
            return StandingsResult(
                groups: cached.groups,
                season: cached.season.isEmpty ? season : cached.season,
                fetchedAt: cached.fetchedAt,
                sourceLabel: cached.sourceLabel,
                isStale: true,
                errorMessage: "\(lastError ?? "排名更新失败")，显示上次缓存"
            )
        }

        return .empty(season: season, errorMessage: lastError ?? "排名数据暂时不可用")
    }

    static func currentSeasonYear(now: Date = Date()) -> Int {
        let components = DateWindow.beijingCalendar.dateComponents([.year, .month], from: now)
        guard let year = components.year, let month = components.month else { return 2026 }
        // NBA 常规赛跨年：7 月之后进入新赛季，1-6 月仍属于前一年开的赛季。
        return month >= 7 ? year : year - 1
    }

    static func seasonLabel(_ year: Int) -> String {
        "\(year)-\(String((year + 1) % 100).padding(toLength: 2, withPad: "0", startingAt: 0))"
    }

    private static func fetchIndex(year: Int) async -> [StandingsGroup]? {
        guard var components = URLComponents(string: Constants.standingsEndpoint) else { return nil }
        components.queryItems = [
            URLQueryItem(name: "_url", value: "/data/index"),
            URLQueryItem(name: "year", value: String(year)),
            URLQueryItem(name: "type", value: "排名"),
            URLQueryItem(name: "tab", value: "排名"),
            URLQueryItem(name: "league_id", value: "924"),
            URLQueryItem(name: "league", value: "NBA"),
            URLQueryItem(name: "_platform", value: "web"),
            URLQueryItem(name: "_env", value: "pc"),
            URLQueryItem(name: "_t", value: String(Int(Date().timeIntervalSince1970)))
        ]
        guard let url = components.url, let data = try? await fetchData(url) else { return nil }
        guard let groups = try? StandingsParser.parse(data), isValid(groups) else { return nil }
        return groups
    }

    private static func fetchFallback() async -> [StandingsGroup]? {
        guard var components = URLComponents(string: Constants.standingsFallbackURL) else { return nil }
        components.queryItems = [URLQueryItem(name: "_t", value: String(Int(Date().timeIntervalSince1970)))]
        guard let url = components.url, let data = try? await fetchData(url) else { return nil }
        guard let groups = try? StandingsParser.parse(data), isValid(groups) else { return nil }
        return groups
    }

    private static func isValid(_ groups: [StandingsGroup]) -> Bool {
        let hasEast = groups.contains { $0.title.contains("东") && !$0.teams.isEmpty }
        let hasWest = groups.contains { $0.title.contains("西") && !$0.teams.isEmpty }
        return hasEast && hasWest && groups.reduce(0) { $0 + $1.teams.count } >= 20
    }

    private static func fetchData(_ url: URL) async throws -> Data {
        var request = URLRequest(url: url, timeoutInterval: Constants.requestTimeout)
        request.setValue(Constants.userAgent, forHTTPHeaderField: "User-Agent")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return data
    }
}
