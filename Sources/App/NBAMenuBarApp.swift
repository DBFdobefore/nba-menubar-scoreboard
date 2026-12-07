import SwiftUI

struct NBAMenuBarApp: App {
    @ObservedObject private var store = ScoreStore.shared

    init() {
        ScoreStore.shared.start()
        if CommandLine.arguments.contains("--show-settings") {
            DispatchQueue.main.async {
                ScoreStore.shared.openSettings()
            }
        }
    }

    var body: some Scene {
        MenuBarExtra {
            MenuBarView().environmentObject(store)
        } label: {
            Group {
                if let image = store.menuBarImage {
                    Image(nsImage: image)
                } else {
                    Text(store.menuBarTitle)
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}
