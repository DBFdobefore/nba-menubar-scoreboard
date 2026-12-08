import SwiftUI

/// 排名列表列宽。表头与数据行必须共用同一组常量，
/// 否则不同 macOS 版本的字体度量差异会让表头与数据错位。
private enum StandingColumns {
    static let rank: CGFloat = 20
    static let logo: CGFloat = 18
    static let record: CGFloat = 48
    static let pct: CGFloat = 46
    static let gb: CGFloat = 38
    static let spacing: CGFloat = 4
}

struct StandingsView: View {
    @EnvironmentObject var store: ScoreStore
    @State private var conference = 0

    private var result: StandingsResult? { store.standings }

    private var selectedGroup: StandingsGroup? {
        guard let result else { return nil }
        let group = conference == 0 ? result.east : result.west
        return group ?? result.groups.first
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Text("NBA 实时排名")
                    .font(.headline)
                Spacer()
                if let result {
                    Text(result.season)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if result == nil {
                VStack(spacing: 10) {
                    ProgressView()
                        .controlSize(.small)
                    Text("正在拉取排名…")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let result, result.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "exclamationmark.triangle")
                        .font(.title3)
                        .foregroundStyle(.orange)
                    Text(store.standingsErrorMessage ?? "排名数据暂时不可用")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                    Button("重新加载") {
                        Task { await store.refreshStandings() }
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if let result {
                HStack(spacing: 6) {
                    conferenceButton("东部", tag: 0)
                    conferenceButton("西部", tag: 1)
                }

                header

                ScrollView {
                    VStack(spacing: 2) {
                        if let group = selectedGroup {
                            ForEach(group.teams) { team in
                                StandingsRow(team: team)
                            }
                        }
                    }
                }
                .scrollIndicators(.hidden)
                .frame(maxWidth: .infinity, maxHeight: .infinity)

                Divider()

                VStack(alignment: .leading, spacing: 2) {
                    Text("更新于 \(format(result.fetchedAt))\(result.isStale ? " · 陈旧数据" : "")")
                        .font(.caption2)
                        .foregroundStyle(result.isStale ? .orange : .secondary)
                    if let error = store.standingsErrorMessage {
                        Text(error)
                            .font(.caption2)
                            .foregroundStyle(.orange)
                            .lineLimit(2)
                    }
                    HStack {
                        Text("数据源: \(result.sourceLabel)")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                        Spacer()
                        Button("刷新") {
                            Task { await store.refreshStandings() }
                        }
                        .buttonStyle(.plain)
                        .font(.caption2)
                    }
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    private func conferenceButton(_ title: String, tag: Int) -> some View {
        Button {
            conference = tag
        } label: {
            Text(title)
                .font(.caption)
                .fontWeight(conference == tag ? .semibold : .regular)
                .frame(maxWidth: .infinity, minHeight: 22)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(conference == tag ? Color.accentColor.opacity(0.18) : Color.secondary.opacity(0.10))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 5)
                        .stroke(conference == tag ? Color.accentColor.opacity(0.5) : Color.clear, lineWidth: 1)
                )
                .foregroundStyle(conference == tag ? Color.accentColor : Color.secondary)
        }
        .buttonStyle(.plain)
    }

    private var header: some View {
        HStack(spacing: StandingColumns.spacing) {
            Text("#")
                .frame(width: StandingColumns.rank, alignment: .leading)
            // 与数据行的队标列对齐（占位）
            Color.clear.frame(width: StandingColumns.logo, height: 1)
            Text("球队")
                .frame(maxWidth: .infinity, alignment: .leading)
            Text("战绩")
                .frame(width: StandingColumns.record, alignment: .trailing)
            Text("胜率")
                .frame(width: StandingColumns.pct, alignment: .trailing)
            Text("胜差")
                .frame(width: StandingColumns.gb, alignment: .trailing)
        }
        .font(.caption2)
        .foregroundStyle(.secondary)
        .padding(.horizontal, 2)
    }

    private func format(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = DateWindow.beijingCalendar
        formatter.timeZone = DateWindow.beijingTimeZone
        formatter.dateFormat = "MM-dd HH:mm:ss"
        return formatter.string(from: date)
    }
}

struct StandingsRow: View {
    @EnvironmentObject var store: ScoreStore

    let team: StandingTeam

    private var isFavorite: Bool {
        guard let abbreviation = team.abbreviation else { return false }
        return store.favoriteTeams.contains(abbreviation)
    }

    /// 连胜统一红、连败统一绿，不再混入其他语义色。
    private var streakColor: Color {
        if team.streak.contains("连胜") { return Color(red: 0.94, green: 0.27, blue: 0.34) }
        if team.streak.contains("连败") { return Color(red: 0.16, green: 0.72, blue: 0.42) }
        return .secondary
    }

    var body: some View {
        HStack(spacing: StandingColumns.spacing) {
            Text("\(team.rank)")
                .font(.system(size: 12, weight: team.rank <= 6 ? .semibold : .regular, design: .monospaced))
                .foregroundStyle(team.rank <= 6 ? Color.accentColor : Color.secondary)
                .frame(width: StandingColumns.rank, alignment: .leading)

            logo

            VStack(alignment: .leading, spacing: 1) {
                HStack(spacing: 3) {
                    if isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundStyle(.yellow)
                    }
                    Text(team.name)
                        .font(.system(size: 12, weight: isFavorite ? .semibold : .regular))
                        .lineLimit(1)
                }
                HStack(spacing: 3) {
                    if let abbreviation = team.abbreviation {
                        Text(abbreviation)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if !team.streak.isEmpty {
                        Text(team.streak)
                            .font(.caption2)
                            .foregroundStyle(streakColor)
                            .lineLimit(1)
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Text(team.record)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .frame(width: StandingColumns.record, alignment: .trailing)

            Text(team.winPercentage)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(width: StandingColumns.pct, alignment: .trailing)

            Text(team.gamesBehindText)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .frame(width: StandingColumns.gb, alignment: .trailing)
        }
        .padding(.vertical, 3)
        .padding(.horizontal, 2)
        .background(
            RoundedRectangle(cornerRadius: 5)
                .fill(isFavorite ? Color.accentColor.opacity(0.10) : Color.clear)
        )
    }

    @ViewBuilder
    private var logo: some View {
        if let abbreviation = team.abbreviation,
           let image = TeamLogo.image(for: abbreviation) {
            Image(nsImage: image)
                .resizable()
                .aspectRatio(contentMode: .fit)
                .frame(width: 18, height: 18)
        } else {
            Circle()
                .fill(Color.accentColor.opacity(0.18))
                .frame(width: 18, height: 18)
                .overlay(
                    Text(String(team.name.prefix(1)))
                        .font(.caption2)
                        .foregroundStyle(Color.accentColor)
                )
        }
    }
}
