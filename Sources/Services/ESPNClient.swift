import Foundation

struct ESPNFetchResult {
    let games: [Game]
    let succeededKeys: Int
    let errors: [String]
}

enum ESPNClient {
    static func fetch(keys: [String]) async -> ESPNFetchResult {
        var responses: [ESPNResponse] = []
        var succeededKeys = 0
        var errors: [String] = []

        await withTaskGroup(of: Result<ESPNResponse, Error>.self) { group in
            for key in keys {
                group.addTask {
                    await fetchKey(key)
                }
            }
            for await result in group {
                switch result {
                case .success(let response):
                    succeededKeys += 1
                    responses.append(response)
                case .failure(let error):
                    errors.append(error.localizedDescription)
                }
            }
        }

        var seen = Set<String>()
        let games = responses.flatMap { ESPNMapper.games(from: $0) }.filter {
            seen.insert($0.id).inserted
        }

        return ESPNFetchResult(games: games, succeededKeys: succeededKeys, errors: errors)
    }

    private static func fetchKey(_ key: String) async -> Result<ESPNResponse, Error> {
        guard let url = URL(string: "\(Constants.espnScoreboardURL)?dates=\(key)") else {
            return .failure(clientError("Invalid URL for key \(key)"))
        }

        var request = URLRequest(url: url, timeoutInterval: Constants.requestTimeout)
        request.setValue(Constants.userAgent, forHTTPHeaderField: "User-Agent")

        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
                let code = (response as? HTTPURLResponse)?.statusCode ?? -1
                return .failure(clientError("ESPN \(key) HTTP \(code)"))
            }
            let decoded = try JSONDecoder().decode(ESPNResponse.self, from: data)
            return .success(decoded)
        } catch {
            return .failure(clientError("ESPN \(key) failed: \(error.localizedDescription)"))
        }
    }

    private static func clientError(_ message: String) -> Error {
        NSError(domain: "NBAScoreboard.ESPN", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
}
