import Foundation

enum Constants {
    static let espnScoreboardURL = "https://site.api.espn.com/apis/site/v2/sports/basketball/nba/scoreboard"
    static let live8URL = "https://www.zhibo8.com/"
    static let standingsEndpoint = "https://stats.qiumibao.com/shuju/public/index.php"
    static let standingsFallbackURL = "https://stats.qiumibao.com/data/json_v2/nba_paihang.htm"
    static let userAgent = "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36"

    static let liveRefreshNanoseconds: UInt64 = 30 * 1_000_000_000
    static let idleRefreshNanoseconds: UInt64 = 300 * 1_000_000_000
    static let standingsRefreshNanoseconds: UInt64 = 300 * 1_000_000_000
    static let staleCacheSeconds: TimeInterval = 2 * 60 * 60
    static let requestTimeout: TimeInterval = 12

    static let favoritesKey = "favoriteTeams"
    static let selectedGameIDsKey = "selectedGameIDs"
    static let titleRotateNanoseconds: UInt64 = 5 * 1_000_000_000
    static let cacheFileName = "cache.json"
    static let standingsCacheFileName = "standings.json"
}
