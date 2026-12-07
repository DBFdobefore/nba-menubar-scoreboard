import Foundation

// All fields are optional on purpose: a single malformed/missing field must not
// invalidate an entire scoreboard response.
struct ESPNResponse: Decodable {
    let events: [ESPNEvent]?
}

struct ESPNEvent: Decodable {
    let id: String?
    let date: String?
    let competitions: [ESPNCompetition]?
    let status: ESPNStatus?
}

struct ESPNCompetition: Decodable {
    let competitors: [ESPNCompetitor]?
    let status: ESPNStatus?
    let date: String?
}

struct ESPNStatus: Decodable {
    let period: Int?
    let displayClock: String?
    let type: ESPNStatusType?
}

struct ESPNStatusType: Decodable {
    let state: String?
    let name: String?
    let detail: String?
    let shortDetail: String?
    let completed: Bool?
}

struct ESPNCompetitor: Decodable {
    let homeAway: String?
    let score: String?
    let team: ESPNTeam?
    let linescores: [ESPNLineScore]?
}

struct ESPNTeam: Decodable {
    let id: String?
    let displayName: String?
    let abbreviation: String?
    let shortDisplayName: String?
}

struct ESPNLineScore: Decodable {
    let displayValue: String?
    let value: Int?
}

enum ESPNMapper {
    static func games(from response: ESPNResponse) -> [Game] {
        (response.events ?? []).compactMap { event in
            guard let eventID = event.id,
                  let startDate = parseDate(event.date ?? event.competitions?.first?.date) else {
                return nil
            }

            let competition = event.competitions?.first
            let status = competition?.status ?? event.status
            let state = GameState(rawValue: status?.type?.state ?? "") ?? .pre
            let competitors = competition?.competitors ?? []

            guard let homeRaw = competitors.first(where: { $0.homeAway == "home" }),
                  let awayRaw = competitors.first(where: { $0.homeAway == "away" }),
                  let homeAbbr = homeRaw.team?.abbreviation,
                  let awayAbbr = awayRaw.team?.abbreviation else {
                return nil
            }

            let home = teamRef(from: homeRaw, abbreviation: homeAbbr, isHome: true)
            let away = teamRef(from: awayRaw, abbreviation: awayAbbr, isHome: false)

            return Game(
                id: eventID,
                startDate: startDate,
                state: state,
                period: status?.period,
                displayClock: status?.displayClock,
                home: home,
                away: away,
                fromFallback: false,
                live8URL: nil
            )
        }
    }

    private static func teamRef(from raw: ESPNCompetitor, abbreviation: String, isHome: Bool) -> TeamRef {
        let canonical = TeamMapper.canonical(abbreviation)
        let english = raw.team?.displayName ?? raw.team?.shortDisplayName ?? canonical
        return TeamRef(
            abbreviation: canonical,
            displayName: english,
            chineseName: TeamMapper.chineseName(for: canonical),
            score: Int(raw.score ?? "") ?? 0,
            isHome: isHome,
            linescores: (raw.linescores ?? []).compactMap { $0.value ?? Int($0.displayValue ?? "") }
        )
    }

    private static func parseDate(_ value: String?) -> Date? {
        guard let value, !value.isEmpty else { return nil }

        let iso = ISO8601DateFormatter()
        iso.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = iso.date(from: value) { return date }

        // ESPN often omits seconds, e.g. "2026-11-17T00:00Z", which ISO8601DateFormatter rejects.
        let formats = [
            "yyyy-MM-dd'T'HH:mm'Z'",
            "yyyy-MM-dd'T'HH:mm:ss'Z'",
            "yyyy-MM-dd'T'HH:mm:ss.SSS'Z'",
            "yyyy-MM-dd'T'HH:mm:ssZZZZZ"
        ]
        for format in formats {
            let formatter = DateFormatter()
            formatter.dateFormat = format
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            if let date = formatter.date(from: value) { return date }
        }
        return nil
    }
}
