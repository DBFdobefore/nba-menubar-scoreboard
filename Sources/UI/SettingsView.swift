import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var store: ScoreStore

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("选择常驻置顶的球队")
                .font(.headline)

            List {
                ForEach(TeamMapper.allTeams) { team in
                    Button {
                        store.toggleFavorite(team.abbreviation)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: store.favoriteTeams.contains(team.abbreviation) ? "star.fill" : "star")
                                .foregroundStyle(store.favoriteTeams.contains(team.abbreviation) ? .yellow : .secondary)
                            Text(team.displayName)
                            Spacer()
                            Text(team.english)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .listStyle(.plain)

            HStack {
                Text("已选 \(store.favoriteTeams.count) 支")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Button("清空") { store.clearFavorites() }
            }
        }
        .padding(16)
        .frame(width: 360, height: 480)
    }
}
