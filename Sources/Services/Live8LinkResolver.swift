import Foundation

enum Live8LinkResolver {
    static func resolve(for game: Game) async -> String? {
        if let url = game.live8URL, !url.isEmpty { return url }

        let map = await LinkMapCache.shared.map()
        let date = beijingDate(game.startDate)
        let key = Live8Fallback.linkKey(
            date: date,
            teamA: game.away.abbreviation,
            teamB: game.home.abbreviation
        )
        return map[key]
    }

    private static func beijingDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = DateWindow.beijingCalendar
        formatter.timeZone = DateWindow.beijingTimeZone
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

private actor LinkMapCache {
    static let shared = LinkMapCache()

    private var map: [String: String]?
    private var fetchedAt: Date?

    func map() async -> [String: String] {
        if let map, let fetchedAt, Date().timeIntervalSince(fetchedAt) < 300 {
            return map
        }

        var result: [String: String] = [:]
        if let url = URL(string: Constants.live8URL) {
            var request = URLRequest(url: url, timeoutInterval: Constants.requestTimeout)
            request.setValue(Constants.userAgent, forHTTPHeaderField: "User-Agent")
            if let (data, response) = try? await URLSession.shared.data(for: request),
               let http = response as? HTTPURLResponse,
               (200...299).contains(http.statusCode) {
                let html = String(decoding: data, as: UTF8.self)
                result = Live8Fallback.linkMap(html: html)
            }
        }

        map = result
        fetchedAt = Date()
        return result
    }
}
