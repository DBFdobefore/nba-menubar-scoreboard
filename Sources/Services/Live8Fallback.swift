import Foundation

enum Live8Fallback {
    static func fetch(now: Date = Date()) async -> [Game] {
        guard let url = URL(string: Constants.live8URL) else { return [] }

        var request = URLRequest(url: url, timeoutInterval: Constants.requestTimeout)
        request.setValue(Constants.userAgent, forHTTPHeaderField: "User-Agent")

        let html: String
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                return []
            }
            html = String(decoding: data, as: UTF8.self)
        } catch {
            return []
        }

        return parse(html: html, now: now)
    }

    static func parse(html: String, now: Date = Date()) -> [Game] {
        var games = parseCards(html: html, now: now)
        if games.isEmpty {
            games = parsePlainText(html: html, now: now)
        }
        return games
    }

    // zhibo8 renders finished games as <a class="_item"> ... <span class="_name">魔术</span>
    // ... <div class="_ct">115 - 105</div> ... <span class="_name">凯尔特人</span> ...
    private static func parseCards(html: String, now: Date) -> [Game] {
        itemBlocks(html: html).enumerated().compactMap { index, item in
            let names = allCaptures(
                pattern: "<span class=\"_name\">([0-9\\u4e00-\\u9fa5]{2,6})</span>",
                in: item.body
            )
            let scores = allCaptures(
                pattern: "<div class=\"_ct\">\\s*(\\d{1,3})\\s*-\\s*(\\d{1,3})\\s*</div>",
                in: item.body,
                groups: [1, 2]
            )
            guard names.count >= 2, scores.count >= 2 else { return nil }
            let dateText = firstCapture(pattern: "/nba/(\\d{4}-\\d{2}-\\d{2})/", in: item.href)
            return makeGame(
                leftName: names[0],
                leftScore: scores[0],
                rightScore: scores[1],
                rightName: names[1],
                finished: true,
                index: index,
                startDate: dateText.flatMap { parseCardDate($0) } ?? now,
                live8URL: absoluteURL(item.href)
            )
        }
    }

    private static func parsePlainText(html: String, now: Date) -> [Game] {
        let plainText = stripHTML(html)
        let pattern = "([\\u4e00-\\u9fa5]{2,6})\\s*(\\d{1,3})\\s*[-–—－:：]\\s*(\\d{1,3})\\s*([\\u4e00-\\u9fa5]{2,6})"
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }

        var games: [Game] = []
        let lines = plainText.split(whereSeparator: \.isNewline)

        for (lineIndex, line) in lines.enumerated() {
            let lineString = String(line)
            let matches = regex.matches(in: lineString, range: NSRange(lineString.startIndex..., in: lineString))
            for (matchIndex, match) in matches.enumerated() {
                guard let leftName = substring(at: 1, in: lineString, match: match),
                      let leftScore = substring(at: 2, in: lineString, match: match),
                      let rightScore = substring(at: 3, in: lineString, match: match),
                      let rightName = substring(at: 4, in: lineString, match: match) else {
                    continue
                }
                let finished = lineString.contains("完场") || lineString.contains("结束")
                if let game = makeGame(
                    leftName: leftName,
                    leftScore: leftScore,
                    rightScore: rightScore,
                    rightName: rightName,
                    finished: finished,
                    index: lineIndex * 100 + matchIndex,
                    startDate: now,
                    live8URL: nil
                ) {
                    games.append(game)
                }
            }
        }
        return games
    }

    private static func makeGame(
        leftName: String,
        leftScore: String,
        rightScore: String,
        rightName: String,
        finished: Bool,
        index: Int,
        startDate: Date,
        live8URL: String?
    ) -> Game? {
        guard let awayAbbr = TeamMapper.abbreviation(for: leftName),
              let homeAbbr = TeamMapper.abbreviation(for: rightName),
              let awayScore = Int(leftScore),
              let homeScore = Int(rightScore) else {
            return nil
        }

        let away = TeamRef(
            abbreviation: awayAbbr,
            displayName: TeamMapper.chineseName(for: awayAbbr),
            chineseName: TeamMapper.chineseName(for: awayAbbr),
            score: awayScore,
            isHome: false,
            linescores: []
        )
        let home = TeamRef(
            abbreviation: homeAbbr,
            displayName: TeamMapper.chineseName(for: homeAbbr),
            chineseName: TeamMapper.chineseName(for: homeAbbr),
            score: homeScore,
            isHome: true,
            linescores: []
        )

        return Game(
            id: "live8-\(index)-\(awayAbbr)-\(homeAbbr)",
            startDate: startDate,
            state: finished ? .post : .inGame,
            period: nil,
            displayClock: nil,
            home: home,
            away: away,
            fromFallback: true,
            live8URL: live8URL
        )
    }

    // MARK: - zhibo8 match links

    /// Stable key for matching an ESPN game to a zhibo8 schedule entry.
    static func linkKey(date: String, teamA: String, teamB: String) -> String {
        let pair = [TeamMapper.canonical(teamA), TeamMapper.canonical(teamB)].sorted()
        return "\(date)|\(pair[0])|\(pair[1])"
    }

    /// Build a map from "BeijingDate|TEAM1|TEAM2" to a zhibo8 match page URL.
    static func linkMap(html: String) -> [String: String] {
        var map: [String: String] = [:]

        // Finished games: news.zhibo8.com/nba/2026-11-17/match...htm
        for item in itemBlocks(html: html) {
            let names = allCaptures(
                pattern: "<span class=\"_name\">([0-9\\u4e00-\\u9fa5]{2,6})</span>",
                in: item.body
            )
            guard names.count >= 2,
                  let date = firstCapture(pattern: "/nba/(\\d{4}-\\d{2}-\\d{2})/", in: item.href),
                  let leftAbbr = TeamMapper.abbreviation(for: names[0]),
                  let rightAbbr = TeamMapper.abbreviation(for: names[1]) else {
                continue
            }
            map[linkKey(date: date, teamA: leftAbbr, teamB: rightAbbr)] = absoluteURL(item.href)
        }

        // Upcoming / live games: <li label="...,球队A,球队B,..." id="saishi123" data-time="YYYY-MM-DD ...">
        for block in html.components(separatedBy: "<li") {
            guard let label = firstCapture(pattern: "label=\"([^\"]*)\"", in: block),
                  let matchID = firstCapture(pattern: "id=\"saishi(\\d+)\"", in: block),
                  let date = firstCapture(pattern: "data-time=\"(\\d{4}-\\d{2}-\\d{2})", in: block) else {
                continue
            }
            let teams = label.split(separator: ",").compactMap { TeamMapper.abbreviation(for: String($0)) }
            guard teams.count >= 2 else { continue }
            let year = String(date.prefix(4))
            let url = "https://www.zhibo8.com/zhibo/nba/\(year)/match\(matchID)v.htm"
            map[linkKey(date: date, teamA: teams[0], teamB: teams[1])] = url
        }

        return map
    }

    private static func absoluteURL(_ href: String) -> String {
        if href.hasPrefix("http") { return href }
        if href.hasPrefix("//") { return "https:" + href }
        if href.hasPrefix("/") { return "https://www.zhibo8.com" + href }
        return "https://www.zhibo8.com/" + href
    }

    private struct ItemBlock {
        let href: String
        let body: String
    }

    private static func itemBlocks(html: String) -> [ItemBlock] {
        let pattern = "<a\\s+href=\"([^\"]+)\"[^>]*class=\"_item\"[^>]*>(.*?)</a>"
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else {
            return []
        }
        return regex.matches(in: html, range: NSRange(html.startIndex..., in: html)).compactMap { match in
            guard let href = substring(at: 1, in: html, match: match),
                  let body = substring(at: 2, in: html, match: match) else {
                return nil
            }
            return ItemBlock(href: href, body: body)
        }
    }

    private static func allCaptures(pattern: String, in text: String, groups: [Int] = [1]) -> [String] {
        guard let regex = try? NSRegularExpression(pattern: pattern, options: [.dotMatchesLineSeparators]) else {
            return []
        }
        var result: [String] = []
        for match in regex.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
            for group in groups {
                if let value = substring(at: group, in: text, match: match) {
                    result.append(value)
                }
            }
        }
        return result
    }

    private static func firstCapture(pattern: String, in text: String) -> String? {
        guard let regex = try? NSRegularExpression(pattern: pattern),
              let match = regex.firstMatch(in: text, range: NSRange(text.startIndex..., in: text)) else {
            return nil
        }
        return substring(at: 1, in: text, match: match)
    }

    private static func parseCardDate(_ text: String) -> Date? {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = DateWindow.beijingCalendar
        formatter.timeZone = DateWindow.beijingTimeZone
        return formatter.date(from: text)
    }

    private static func substring(at index: Int, in text: String, match: NSTextCheckingResult) -> String? {
        let range = match.range(at: index)
        guard range.location != NSNotFound,
              let swiftRange = Range(range, in: text) else {
            return nil
        }
        return String(text[swiftRange])
    }

    private static func stripHTML(_ html: String) -> String {
        var text = html
        let patterns = [
            "<script[^>]*>.*?</script>",
            "<style[^>]*>.*?</style>"
        ]
        for pattern in patterns {
            text = text.replacingOccurrences(of: pattern, with: " ", options: [.regularExpression, .caseInsensitive])
        }
        text = text.replacingOccurrences(of: "<[^>]+>", with: "\n", options: .regularExpression)
        text = text.replacingOccurrences(of: "&nbsp;", with: " ")
        text = text.replacingOccurrences(of: "&amp;", with: "&")
        return text
    }
}
