import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var padViewModel: PadActionsViewModel

    var body: some View {
        TabView {
            PadActionsView()
                .tabItem {
                    Label("Pads", systemImage: "square.grid.3x3.fill")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
        .overlay(alignment: .bottom) {
            LoggingOverlay(entries: padViewModel.logEntries)
                .padding(.bottom, 16)
                .padding(.horizontal)
        }
    }
}
