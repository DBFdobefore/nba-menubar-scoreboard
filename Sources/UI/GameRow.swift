import SwiftUI

struct GameRow: View {
    @EnvironmentObject var store: ScoreStore

    let game: Game
    let isFavorite: Bool

    private var selected: Bool { store.isSelected(game.id) }

    var body: some View {
        HStack(alignment: .center, spacing: 5) {
            Button {
                store.toggleSelected(game.id)
            } label: {
                Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 13))
                    .foregroundStyle(selected ? Color.accentColor : Color.secondary)
            }
            .buttonStyle(.plain)
            .help(selected ? "取消在菜单栏显示这场" : "在菜单栏显示这场比分")

            HStack(alignment: .center, spacing: 7) {
                VStack(alignment: .leading, spacing: 3) {
                    teamLine(name: game.away.shortName, abbreviation: game.away.abbreviation)
                    teamLine(name: game.home.shortName, abbreviation: game.home.abbreviation)
                }

                Spacer(minLength: 2)

                VStack(alignment: .trailing, spacing: 3) {
                    Text(scoreText(game.away.score))
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    Text(scoreText(game.home.score))
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                }

                Divider().frame(height: 26)

                VStack(alignment: .trailing, spacing: 2) {
                    HStack(spacing: 2) {
                        Text(game.statusText)
                            .font(.caption2)
                            .foregroundStyle(statusColor)
                        Image(systemName: "arrow.up.right")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    if game.fromFallback {
                        Text("直播吧")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .contentShape(Rectangle())
            .onTapGesture {
                store.openLive8(for: game)
            }
            .help("点击打开直播吧比赛页看技术统计")
        }
        .padding(.vertical, 3)
        .padding(.horizontal, 2)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(selected ? Color.accentColor.opacity(0.16)
                      : (isFavorite ? Color.accentColor.opacity(0.08) : Color.clear))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .stroke(selected ? Color.accentColor.opacity(0.5) : Color.clear, lineWidth: 1)
        )
    }

    @ViewBuilder
    private func teamLine(name: String, abbreviation: String) -> some View {
        HStack(spacing: 4) {
            if isFavorite {
                Image(systemName: "star.fill")
                    .font(.caption2)
                    .foregroundStyle(.yellow)
            }
            Text(name)
                .font(.system(size: 12, weight: isFavorite ? .semibold : .regular))
            Text(abbreviation)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    private func scoreText(_ score: Int) -> String {
        game.state == .pre ? "-" : "\(score)"
    }

    private var statusColor: Color {
        switch game.state {
        case .inGame: return .red
        case .pre: return .blue
        case .post: return .secondary
        }
    }
}
