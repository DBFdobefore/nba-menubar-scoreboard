import Foundation

/// 直播吧数据页（stats.qiumibao.com）排名行的值有时是字符串、有时是数字。
/// 统一转成字符串后再做业务解析，避免接口字段类型漂移导致整个排名解析失败。
struct LooseString: Decodable {
    let text: String

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let value = try? container.decode(String.self) {
            text = value
        } else if let value = try? container.decode(Int.self) {
            text = String(value)
        } else if let value = try? container.decode(Double.self) {
            text = String(value)
        } else if container.decodeNil() {
            text = ""
        } else {
            text = ""
        }
    }
}

private struct StandingsRowDTO: Decodable {
    let rank: LooseString
    let teamName: LooseString
    let teamID: LooseString
    let games: LooseString
    let wins: LooseString
    let losses: LooseString
    let winPercentage: LooseString
    let gamesBehind: LooseString
    let points: LooseString
    let streak: LooseString
    let tag: LooseString?

    enum CodingKeys: String, CodingKey {
        case rank = "排名"
        case teamName = "球队"
        case teamID = "teamId"
        case games = "场数"
        case wins = "胜"
        case losses = "负"
        case winPercentage = "胜率"
        case gamesBehind = "胜差"
        case points = "积分"
        case streak = "近况"
        case tag = "标签"
    }

    var standing: StandingTeam {
        let name = teamName.text.trimmingCharacters(in: .whitespacesAndNewlines)
        let abbreviation = TeamMapper.abbreviation(for: name)
        return StandingTeam(
            rank: Int(rank.text) ?? 0,
            name: name,
            abbreviation: abbreviation,
            games: Int(games.text) ?? 0,
            wins: Int(wins.text) ?? 0,
            losses: Int(losses.text) ?? 0,
            winPercentage: winPercentage.text,
            gamesBehind: gamesBehind.text.trimmingCharacters(in: .whitespacesAndNewlines),
            points: Int(points.text),
            streak: streak.text.trimmingCharacters(in: .whitespacesAndNewlines),
            tag: tag?.text.trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }
}

private struct StandingsGroupDTO: Decodable {
    let title: LooseString
    let list: [StandingsRowDTO]
}

private struct StandingsResponseDTO: Decodable {
    let data: [StandingsGroupDTO]
}

struct StandingTeam: Identifiable, Hashable, Codable {
    let rank: Int
    let name: String
    let abbreviation: String?
    let games: Int
    let wins: Int
    let losses: Int
    let winPercentage: String
    let gamesBehind: String
    let points: Int?
    let streak: String
    let tag: String?

    var id: String { abbreviation ?? "\(name)-\(rank)" }
    var record: String { "\(wins)-\(losses)" }

    var gamesBehindText: String {
        gamesBehind.isEmpty ? "-" : gamesBehind
    }
}

struct StandingsGroup: Identifiable, Hashable, Codable {
    let title: String
    let teams: [StandingTeam]

    var id: String { title }
}

struct StandingsResult: Codable {
    let groups: [StandingsGroup]
    let season: String
    let fetchedAt: Date
    let sourceLabel: String
    let isStale: Bool
    let errorMessage: String?

    var east: StandingsGroup? { groups.first { $0.title.contains("东") } }
    var west: StandingsGroup? { groups.first { $0.title.contains("西") } }
    var isEmpty: Bool { groups.allSatisfy { $0.teams.isEmpty } }

    func markedStale() -> StandingsResult {
        StandingsResult(
            groups: groups,
            season: season,
            fetchedAt: fetchedAt,
            sourceLabel: sourceLabel,
            isStale: true,
            errorMessage: errorMessage
        )
    }

    static func empty(season: String, errorMessage: String?) -> StandingsResult {
        StandingsResult(
            groups: [],
            season: season,
            fetchedAt: Date(),
            sourceLabel: "直播吧数据",
            isStale: false,
            errorMessage: errorMessage
        )
    }
}

enum StandingsParser {
    static func parse(_ data: Data) throws -> [StandingsGroup] {
        let response = try JSONDecoder().decode(StandingsResponseDTO.self, from: data)
        return response.data.compactMap { group in
            let title = group.title.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !title.isEmpty else { return nil }
            return StandingsGroup(
                title: title,
                teams: group.list.map(\.standing).filter { $0.rank > 0 }
            )
        }
    }
}
