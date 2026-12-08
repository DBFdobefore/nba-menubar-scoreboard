import Foundation
import AppKit

enum DumpCommand {
    private final class ExitBox {
        var code: Int32 = 0
    }

    static func run() -> Int32 {
        let args = CommandLine.arguments
        var dateString: String?
        var source = "auto"
        if CommandLine.arguments.contains("--links") { source = "links" }
        if CommandLine.arguments.contains("--title") { source = "title" }
        if CommandLine.arguments.contains("--menubar-image") { source = "menubar-image" }
        if CommandLine.arguments.contains("--standings") { source = "standings" }

        var index = 1
        while index < args.count {
            if args[index] == "--links" {
                source = "links"
            } else if args[index] == "--title" {
                source = "title"
            } else if args[index] == "--menubar-image" {
                source = "menubar-image"
            } else if args[index] == "--standings" {
                source = "standings"
            } else if args[index] == "--date", index + 1 < args.count {
                dateString = args[index + 1]
                index += 1
            } else if args[index] == "--source", index + 1 < args.count {
                source = args[index + 1].lowercased()
                index += 1
            }
            index += 1
        }

        let box = ExitBox()
        let semaphore = DispatchSemaphore(value: 0)
        Task.detached {
            box.code = await perform(dateString: dateString, source: source)
            semaphore.signal()
        }
        semaphore.wait()
        return box.code
    }

    private static func perform(dateString: String?, source: String) async -> Int32 {
        let window = dateString.flatMap { DateWindow.compute(dateString: $0) } ?? DateWindow.compute()

        if source == "standings" {
            let result = await StandingsService.fetch()
            print("[STANDINGS] \(result.season) | \(result.sourceLabel) | \(format(result.fetchedAt))\(result.isStale ? " (陈旧)" : "")")
            for group in result.groups {
                print("[\(group.title)] \(group.teams.count) 队")
                for team in group.teams {
                    let abbr = team.abbreviation.map { "(\($0))" } ?? ""
                    print("  \(team.rank). \(team.name)\(abbr)  \(team.record)  胜率 \(team.winPercentage)  胜差 \(team.gamesBehindText)  近况 \(team.streak)")
                }
            }
            if let error = result.errorMessage {
                FileHandle.standardError.write("ERROR: \(error)\n".data(using: .utf8)!)
                return result.isEmpty ? 1 : 0
            }
            return result.isEmpty ? 1 : 0
        }

        if source == "title" {
            let result = await ScoreService.fetch(window: window)
            let selectedIDs = UserDefaults.standard.stringArray(forKey: Constants.selectedGameIDsKey) ?? []
            let favorites = UserDefaults.standard.stringArray(forKey: Constants.favoritesKey) ?? []
            let selected = selectedIDs.compactMap { id in result.games.first { $0.id == id } }
            print("[TITLE] \(result.dayKey) | selected=\(selected.count) favoriteTeams=\(favorites.joined(separator: ","))")
            let rounds = max(1, selected.count)
            for index in 0..<rounds {
                let title = ScoreStore.makeTitle(
                    games: result.games,
                    selected: selected,
                    selectedIndex: index,
                    favoriteTeams: favorites
                )
                print("  [\(index + 1)/\(rounds)] \(title)")
            }
            return 0
        }

        if source == "menubar-image" {
            let result = await ScoreService.fetch(window: window)
            let selectedIDs = UserDefaults.standard.stringArray(forKey: Constants.selectedGameIDsKey) ?? []
            let selected = selectedIDs.compactMap { id in result.games.first { $0.id == id } }
            guard let game = selected.first ?? result.games.first else {
                FileHandle.standardError.write("No game to render\n".data(using: .utf8)!)
                return 1
            }
            let suffix = selected.count > 1 ? " 1/\(selected.count)" : ""
            guard let image = TeamLogo.menuBarImage(
                away: game.away.abbreviation,
                home: game.home.abbreviation,
                score: "\(game.away.score)-\(game.home.score)",
                suffix: suffix
            ), let tiff = image.tiffRepresentation,
               let png = NSBitmapImageRep(data: tiff)?.representation(using: .png, properties: [:]) else {
                FileHandle.standardError.write("Render failed\n".data(using: .utf8)!)
                return 1
            }
            let path = "/tmp/nba_menubar_render.png"
            try? png.write(to: URL(fileURLWithPath: path))
            print("[MENUBAR-IMAGE] \(game.menuTitle) -> \(path) size=\(image.size.width)x\(image.size.height)")
            return 0
        }

        if source == "links" {
            let fetched = await ESPNClient.fetch(keys: window.keys)
            let games = DateWindow.sortedForDisplay(DateWindow.filter(fetched.games, dayKey: window.dayKey))
            print("[LINKS] \(window.dayKey) | \(games.count) 场")
            for game in games {
                let link = await Live8LinkResolver.resolve(for: game)
                print("  \(game.menuTitle) -> \(link ?? "NO LINK")")
            }
            return 0
        }

        let result: FetchResult
        switch source {
        case "espn":
            let fetched = await ESPNClient.fetch(keys: window.keys)
            let games = DateWindow.sortedForDisplay(DateWindow.filter(fetched.games, dayKey: window.dayKey))
            print("[ESPN] keys=\(window.keys.joined(separator: ",")) succeeded=\(fetched.succeededKeys)/\(window.keys.count) rawGames=\(fetched.games.count)")
            result = FetchResult(
                games: games,
                source: .espn,
                dayKey: window.dayKey,
                fetchedAt: Date(),
                isStale: false,
                errorMessage: fetched.errors.first
            )
        case "live8":
            let fetchedFallback = await Live8Fallback.fetch()
            let games = DateWindow.sortedForDisplay(DateWindow.filter(fetchedFallback, dayKey: window.dayKey))
            result = FetchResult(
                games: games,
                source: .live8,
                dayKey: window.dayKey,
                fetchedAt: Date(),
                isStale: false,
                errorMessage: nil
            )
        case "cache":
            if let cached = CacheStore.load(dayKey: window.dayKey) {
                result = FetchResult(
                    games: cached.games,
                    source: .cache,
                    dayKey: window.dayKey,
                    fetchedAt: cached.fetchedAt,
                    isStale: CacheStore.isStale(cached),
                    errorMessage: nil
                )
            } else {
                FileHandle.standardError.write("No cache for \(window.dayKey)\n".data(using: .utf8)!)
                return 1
            }
        default:
            result = await ScoreService.fetch(window: window)
        }

        print("[\(result.source.label)] 北京时间 \(result.dayKey) | 更新于 \(format(result.fetchedAt))\(result.isStale ? " (陈旧)" : "")")
        print("比赛 \(result.games.count) 场")

        for game in result.games {
            let away = "\(game.away.shortName)(\(game.away.abbreviation))"
            let home = "\(game.home.shortName)(\(game.home.abbreviation))"
            let link = game.live8URL.map { " | \($0)" } ?? ""
            print("  [\(game.id)] \(away) \(game.away.score) - \(game.home.score) \(home) | \(game.statusText) | 北京 \(game.startTimeBJ) | \(game.state.rawValue)\(game.fromFallback ? " [直播吧]" : "")\(link)")
        }

        if let error = result.errorMessage {
            FileHandle.standardError.write("ERROR: \(error)\n".data(using: .utf8)!)
            return result.games.isEmpty ? 1 : 0
        }
        if result.games.isEmpty {
            print("[OK] 今日无比赛")
        } else {
            print("[OK] source=\(result.source.rawValue) games=\(result.games.count)")
        }
        return 0
    }

    private static func format(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = DateWindow.beijingCalendar
        formatter.timeZone = DateWindow.beijingTimeZone
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }
}
