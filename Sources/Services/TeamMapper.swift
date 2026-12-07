import Foundation

enum TeamMapper {
    struct Team: Identifiable, Hashable {
        let abbreviation: String
        let chinese: String
        let english: String

        var id: String { abbreviation }
        var displayName: String { "\(chinese)  \(abbreviation)" }
    }

    static let allTeams: [Team] = [
        Team(abbreviation: "BOS", chinese: "凯尔特人", english: "Celtics"),
        Team(abbreviation: "BKN", chinese: "篮网", english: "Nets"),
        Team(abbreviation: "NYK", chinese: "尼克斯", english: "Knicks"),
        Team(abbreviation: "PHI", chinese: "76人", english: "76ers"),
        Team(abbreviation: "TOR", chinese: "猛龙", english: "Raptors"),
        Team(abbreviation: "CHI", chinese: "公牛", english: "Bulls"),
        Team(abbreviation: "CLE", chinese: "骑士", english: "Cavaliers"),
        Team(abbreviation: "DET", chinese: "活塞", english: "Pistons"),
        Team(abbreviation: "IND", chinese: "步行者", english: "Pacers"),
        Team(abbreviation: "MIL", chinese: "雄鹿", english: "Bucks"),
        Team(abbreviation: "ATL", chinese: "老鹰", english: "Hawks"),
        Team(abbreviation: "CHA", chinese: "黄蜂", english: "Hornets"),
        Team(abbreviation: "MIA", chinese: "热火", english: "Heat"),
        Team(abbreviation: "ORL", chinese: "魔术", english: "Magic"),
        Team(abbreviation: "WSH", chinese: "奇才", english: "Wizards"),
        Team(abbreviation: "DEN", chinese: "掘金", english: "Nuggets"),
        Team(abbreviation: "MIN", chinese: "森林狼", english: "Timberwolves"),
        Team(abbreviation: "OKC", chinese: "雷霆", english: "Thunder"),
        Team(abbreviation: "POR", chinese: "开拓者", english: "Trail Blazers"),
        Team(abbreviation: "UTA", chinese: "爵士", english: "Jazz"),
        Team(abbreviation: "GSW", chinese: "勇士", english: "Warriors"),
        Team(abbreviation: "LAC", chinese: "快船", english: "Clippers"),
        Team(abbreviation: "LAL", chinese: "湖人", english: "Lakers"),
        Team(abbreviation: "PHX", chinese: "太阳", english: "Suns"),
        Team(abbreviation: "SAC", chinese: "国王", english: "Kings"),
        Team(abbreviation: "DAL", chinese: "独行侠", english: "Mavericks"),
        Team(abbreviation: "HOU", chinese: "火箭", english: "Rockets"),
        Team(abbreviation: "MEM", chinese: "灰熊", english: "Grizzlies"),
        Team(abbreviation: "NOP", chinese: "鹈鹕", english: "Pelicans"),
        Team(abbreviation: "SAS", chinese: "马刺", english: "Spurs")
    ]

    private static let aliases: [String: String] = [
        "小牛": "DAL",
        "七六人": "PHI",
        "塞尔提克": "BOS",
        "洛杉矶湖人": "LAL",
        "金州勇士": "GSW",
        "纽约尼克斯": "NYK",
        "萨克拉门托国王": "SAC",
        "菲尼克斯太阳": "PHX"
    ]

    private static let chineseToAbbreviation: [String: String] = {
        var map: [String: String] = [:]
        for team in allTeams {
            map[team.chinese] = team.abbreviation
        }
        for (alias, abbreviation) in aliases {
            map[alias] = abbreviation
        }
        return map
    }()

    private static let abbreviationAliases: [String: String] = [
        "GS": "GSW",      // ESPN short form for Golden State
        "GSW": "GSW",
        "NO": "NOP",      // ESPN short form for New Orleans
        "NOP": "NOP",
        "NY": "NYK",
        "SA": "SAS",
        "UTAH": "UTA",    // ESPN returns 4-letter form for Utah Jazz
        "UTA": "UTA",
        "MIL": "MIL",     // Milwaukee Bucks
        "MILW": "MIL",
        "WAS": "WSH",     // Washington Wizards alternative form
        "WSH": "WSH",
        "SACRAMENTO": "SAC",
        "PHX": "PHX"
    ]

    private static let abbreviationToChinese: [String: String] = {
        var map: [String: String] = [:]
        for team in allTeams {
            map[team.abbreviation] = team.chinese
        }
        return map
    }()

    static func canonical(_ abbreviation: String) -> String {
        abbreviationAliases[abbreviation] ?? abbreviation
    }

    static func chineseName(for abbreviation: String) -> String {
        abbreviationToChinese[canonical(abbreviation)] ?? canonical(abbreviation)
    }

    static func abbreviation(for chineseName: String) -> String? {
        let trimmed = chineseName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let exact = chineseToAbbreviation[trimmed] { return exact }

        let keys = chineseToAbbreviation.keys.sorted { $0.count > $1.count }
        for key in keys where trimmed.contains(key) {
            return chineseToAbbreviation[key]
        }
        return nil
    }
}
