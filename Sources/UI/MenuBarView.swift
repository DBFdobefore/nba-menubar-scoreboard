import SwiftUI

struct MenuBarView: View {
    @EnvironmentObject var store: ScoreStore
    @State private var tab = 0

    var body: some View {
        VStack(spacing: 0) {
            // 自定义分段标签：与弹窗共用同一背景，避免原生 TabView 顶部那条异色横条。
            HStack(spacing: 4) {
                tabButton("比分", tag: 0)
                tabButton("排名", tag: 1)
            }
            .padding(.horizontal, 12)
            .padding(.top, 14)
            .padding(.bottom, 10)

            Group {
                if tab == 0 {
                    ScoresTabView()
                } else {
                    StandingsView()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)

            Divider()

            HStack {
                Button {
                    store.openSettings()
                } label: {
                    Image(systemName: "gearshape")
                        .font(.system(size: 13, weight: .regular))
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
                .help("设置主队")

                Spacer()

                Button {
                    store.quit()
                } label: {
                    Text("退出 NBA 比分")
                        .font(.caption2)
                        .foregroundStyle(.red)
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
        }
        .frame(width: 360, height: 480)
    }

    private func tabButton(_ title: String, tag: Int) -> some View {
        Button {
            withAnimation(.easeInOut(duration: 0.15)) { tab = tag }
        } label: {
            Text(title)
                .font(.caption)
                .fontWeight(tab == tag ? .semibold : .regular)
                .frame(maxWidth: .infinity, minHeight: 24)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(tab == tag ? Color.accentColor.opacity(0.22) : Color.secondary.opacity(0.08))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .stroke(tab == tag ? Color.accentColor.opacity(0.45) : Color.clear, lineWidth: 1)
                )
                .foregroundStyle(tab == tag ? Color.accentColor : Color.secondary)
                .contentShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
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
