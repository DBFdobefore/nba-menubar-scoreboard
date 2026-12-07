import Foundation

enum GameState: String, Codable {
    case pre
    case inGame = "in"
    case post

    var sortOrder: Int {
        switch self {
        case .inGame: return 0
        case .pre: return 1
        case .post: return 2
        }
    }
}

enum DataSource: String, Codable {
    case espn
    case live8
    case cache

    var label: String {
        switch self {
        case .espn: return "ESPN"
        case .live8: return "直播吧"
        case .cache: return "本地缓存"
        }
    }
}

struct TeamRef: Codable, Identifiable {
    let abbreviation: String
    let displayName: String
    let chineseName: String
    let score: Int
    let isHome: Bool
    let linescores: [Int]

    var id: String { abbreviation }

    var shortName: String {
        chineseName.isEmpty ? abbreviation : chineseName
    }
}

struct Game: Identifiable, Codable {
    let id: String
    let startDate: Date
    let state: GameState
    let period: Int?
    let displayClock: String?
    let home: TeamRef
    let away: TeamRef
    var fromFallback: Bool
    var live8URL: String?

    var menuTitle: String {
        "\(away.abbreviation) \(away.score)-\(home.score) \(home.abbreviation)"
    }

    var startTimeBJ: String {
        let formatter = DateFormatter()
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        formatter.dateFormat = "HH:mm"
        return formatter.string(from: startDate)
    }

    var statusText: String {
        switch state {
        case .pre:
            return "\(startTimeBJ) 开赛"
        case .inGame:
            if let period = period {
                let clock = displayClock?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
                return clock.isEmpty ? "第\(period)节" : "第\(period)节 \(clock)"
            }
            return "进行中"
        case .post:
            return "终场"
        }
    }

    func involves(team abbreviation: String) -> Bool {
        home.abbreviation == abbreviation || away.abbreviation == abbreviation
    }
}
