import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject var store: ScoreStore
    @State private var tab = 0

    var body: some View {
        VStack(spacing: 0) {
            TabView(selection: $tab) {
                ScoresTabView()
                    .tabItem {
                        Label("比分", systemImage: "chart.bar.fill")
                    }
                    .tag(0)

                StandingsView()
                    .tabItem {
                        Label("排名", systemImage: "trophy.fill")
                    }
                    .tag(1)
            }

            Divider()

            HStack {
                Spacer()
                Button {
                    store.openSettings()
                } label: {
                    Text("设置…").font(.caption2)
                }
                .buttonStyle(.plain)

                Text("·").font(.caption2).foregroundStyle(.secondary)

                Button {
                    store.quit()
                } label: {
                    Text("退出 NBA 比分")
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .padding(.vertical, 7)
        }
        .frame(width: 360, height: 480)
    }
}

private struct ScoresTabView: View {
    @EnvironmentObject var store: ScoreStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("NBA · 北京时间").font(.headline)
                    Spacer()
                    Text("\(store.games.count) 场").font(.caption).foregroundStyle(.secondary)
                }

                if !store.selectedGames.isEmpty {
                    Text("已选 \(store.selectedGames.count) 场在菜单栏轮播 · 点圆点取消")
                        .font(.caption2)
                        .foregroundStyle(Color.accentColor)
                }

                if store.games.isEmpty {
                    Text(store.errorMessage ?? "今日无比赛")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity, alignment: .center)
                        .padding(.vertical, 24)
                } else {
                    section("我的球队 ⭐", store.favoriteGames)
                    section("进行中", store.games.filter { $0.state == .inGame })
                    section("未开始", store.games.filter { $0.state == .pre })
                    section("已结束", store.games.filter { $0.state == .post })
                }

                Divider()

                HStack {
                    Text("数据源: \(store.dataSource.label)")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    Spacer()
                }

                if let updated = store.lastUpdated {
                    Text("更新于 \(format(updated))\(store.isStale ? " · 陈旧数据" : "")")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                if let error = store.errorMessage, !store.games.isEmpty {
                    Text(error)
                        .font(.caption2)
                        .foregroundStyle(.orange)
                        .lineLimit(2)
                }
            }
            .padding(12)
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ games: [Game]) -> some View {
        if !games.isEmpty {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(games) { game in
                    GameRow(game: game, isFavorite: isFavorite(game))
                }
            }
        }
    }

    private func isFavorite(_ game: Game) -> Bool {
        store.favoriteTeams.contains { game.involves(team: $0) }
    }

    private func format(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = DateWindow.beijingCalendar
        formatter.timeZone = DateWindow.beijingTimeZone
        formatter.dateFormat = "MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }
}
