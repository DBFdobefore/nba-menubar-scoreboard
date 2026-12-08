import Foundation
import Combine
import SwiftUI
import AppKit

final class ScoreStore: ObservableObject {
    static let shared = ScoreStore()

    @Published var games: [Game] = []
    @Published var favoriteTeams: [String] = []
    @Published var selectedGameIDs: [String] = []
    @Published var titleIndex: Int = 0
    @Published var lastUpdated: Date?
    @Published var dataSource: DataSource = .espn
    @Published var isStale = false
    @Published var errorMessage: String?
    @Published var standings: StandingsResult?
    @Published var standingsErrorMessage: String?

    private var loopTask: Task<Void, Never>?
    private var titleTask: Task<Void, Never>?
    private var standingsTask: Task<Void, Never>?
    private var settingsWindow: NSWindow?

    private init() {
        favoriteTeams = UserDefaults.standard.stringArray(forKey: Constants.favoritesKey) ?? []
        selectedGameIDs = UserDefaults.standard.stringArray(forKey: Constants.selectedGameIDsKey) ?? []
    }

    func start() {
        guard loopTask == nil else { return }
        loopTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.refreshOnce()
                let hasLive = self.games.contains { $0.state == .inGame }
                let nanos = hasLive ? Constants.liveRefreshNanoseconds : Constants.idleRefreshNanoseconds
                try? await Task.sleep(nanoseconds: nanos)
            }
        }

        NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task {
                await self?.refreshOnce()
                await self?.refreshStandings()
            }
        }

        standingsTask = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                await self.refreshStandings()
                try? await Task.sleep(nanoseconds: Constants.standingsRefreshNanoseconds)
            }
        }

        titleTask = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: Constants.titleRotateNanoseconds)
                await self?.rotateTitle()
            }
        }
    }

    @MainActor
    private func rotateTitle() {
        guard selectedGameIDs.count > 1 else { return }
        titleIndex = (titleIndex + 1) % selectedGameIDs.count
    }

    func stop() {
        loopTask?.cancel()
        loopTask = nil
        titleTask?.cancel()
        titleTask = nil
        standingsTask?.cancel()
        standingsTask = nil
    }

    /// 面板里的退出入口：先停掉轮询任务，再退出进程。
    func quit() {
        stop()
        NSApp.terminate(nil)
    }

    func toggleFavorite(_ abbreviation: String) {
        let canonical = TeamMapper.canonical(abbreviation)
        if let index = favoriteTeams.firstIndex(of: canonical) {
            favoriteTeams.remove(at: index)
        } else {
            favoriteTeams.append(canonical)
        }
        UserDefaults.standard.set(favoriteTeams, forKey: Constants.favoritesKey)
    }

    func clearFavorites() {
        favoriteTeams.removeAll()
        UserDefaults.standard.removeObject(forKey: Constants.favoritesKey)
    }

    func isSelected(_ gameID: String) -> Bool {
        selectedGameIDs.contains(gameID)
    }

    func toggleSelected(_ gameID: String) {
        if let index = selectedGameIDs.firstIndex(of: gameID) {
            selectedGameIDs.remove(at: index)
        } else {
            selectedGameIDs.append(gameID)
        }
        UserDefaults.standard.set(selectedGameIDs, forKey: Constants.selectedGameIDsKey)
        titleIndex = 0
    }

    var selectedGames: [Game] {
        selectedGameIDs.compactMap { id in games.first { $0.id == id } }
    }

    /// SettingsLink does not reliably work inside a LSUIElement menu bar extra,
    /// so we own a plain NSWindow instead.
    func openSettings() {
        if let window = settingsWindow, window.isVisible {
            NSApp.activate(ignoringOtherApps: true)
            window.makeKeyAndOrderFront(nil)
            window.orderFrontRegardless()
            return
        }

        let controller = NSHostingController(rootView: SettingsView().environmentObject(self))
        let window = NSWindow(contentViewController: controller)
        window.title = "NBA 比分 · 主队设置"
        window.styleMask = [.titled, .closable, .miniaturizable]
        window.setContentSize(NSSize(width: 380, height: 520))
        window.center()
        window.isReleasedWhenClosed = false
        settingsWindow = window

        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
    }

    func openLive8(for game: Game) {
        Task { @MainActor in
            var urlString = game.live8URL
            if urlString == nil {
                urlString = await Live8LinkResolver.resolve(for: game)
            }
            guard let urlString, let url = URL(string: urlString) else { return }
            NSWorkspace.shared.open(url)
        }
    }

    var favoriteGames: [Game] {
        games.filter { game in
            favoriteTeams.contains { game.involves(team: $0) }
        }
    }

    private struct MenuBarDisplay {
        let game: Game?
        let text: String
        let suffix: String
    }

    var menuBarTitle: String {
        Self.makeTitle(
            games: games,
            selected: selectedGames,
            selectedIndex: titleIndex,
            favoriteTeams: favoriteTeams
        )
    }

    var menuBarGame: Game? {
        Self.makeDisplay(
            games: games,
            selected: selectedGames,
            selectedIndex: titleIndex,
            favoriteTeams: favoriteTeams
        ).game
    }

    var menuBarScoreText: String {
        guard let game = menuBarGame else { return "" }
        return Self.inlineText(for: game)
    }

    var menuBarSuffix: String {
        Self.makeDisplay(
            games: games,
            selected: selectedGames,
            selectedIndex: titleIndex,
            favoriteTeams: favoriteTeams
        ).suffix
    }

    var menuBarImage: NSImage? {
        guard let game = menuBarGame else { return nil }
        return TeamLogo.menuBarImage(
            away: game.away.abbreviation,
            home: game.home.abbreviation,
            score: menuBarScoreText,
            suffix: menuBarSuffix
        )
    }

    /// Pure title logic, also used by the --title debug command.
    static func makeTitle(
        games: [Game],
        selected: [Game],
        selectedIndex: Int,
        favoriteTeams: [String]
    ) -> String {
        let display = makeDisplay(
            games: games,
            selected: selected,
            selectedIndex: selectedIndex,
            favoriteTeams: favoriteTeams
        )
        return trim(display.text + display.suffix)
    }

    private static func makeDisplay(
        games: [Game],
        selected: [Game],
        selectedIndex: Int,
        favoriteTeams: [String]
    ) -> MenuBarDisplay {
        if !selected.isEmpty {
            let index = selectedIndex % selected.count
            let game = selected[index]
            let suffix = selected.count > 1 ? " \(index + 1)/\(selected.count)" : ""
            return MenuBarDisplay(game: game, text: baseTitle(for: game), suffix: suffix)
        }

        let favorites = games.filter { game in
            favoriteTeams.contains { game.involves(team: $0) }
        }
        let live = games.filter { $0.state == .inGame }
        let upcoming = games.filter { $0.state == .pre }
        let finished = games.filter { $0.state == .post }

        if let game = favorites.first(where: { $0.state == .inGame }) ?? live.first {
            let suffix = live.count > 1 ? " +\(live.count - 1)" : ""
            return MenuBarDisplay(game: game, text: baseTitle(for: game), suffix: suffix)
        }
        if let game = favorites.first(where: { $0.state == .pre }) ?? upcoming.first {
            return MenuBarDisplay(game: game, text: baseTitle(for: game), suffix: "")
        }
        if let game = favorites.first ?? finished.first {
            return MenuBarDisplay(game: game, text: baseTitle(for: game), suffix: "")
        }
        return MenuBarDisplay(game: nil, text: "无比赛", suffix: "")
    }

    private static func baseTitle(for game: Game) -> String {
        if game.state == .pre {
            return "\(game.startTimeBJ) \(game.away.abbreviation)@\(game.home.abbreviation)"
        }
        return game.menuTitle
    }

    /// Compact text shown between the two logos in the menu bar.
    private static func inlineText(for game: Game) -> String {
        if game.state == .pre { return game.startTimeBJ }
        return "\(game.away.score)-\(game.home.score)"
    }

    private static func trim(_ text: String) -> String {
        text.count > 26 ? String(text.prefix(25)) + "…" : text
    }

    @MainActor
    func refreshStandings() async {
        let result = await StandingsService.fetch()
        standings = result
        standingsErrorMessage = result.errorMessage
    }

    private func refreshOnce() async {
        let result = await ScoreService.fetch()
        await MainActor.run {
            self.games = result.games
            self.lastUpdated = result.fetchedAt
            self.dataSource = result.source
            self.isStale = result.isStale
            self.errorMessage = result.errorMessage
        }
    }
}
