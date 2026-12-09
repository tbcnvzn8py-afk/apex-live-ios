import SwiftUI

@main
struct ApexLiveApp: App {
    @StateObject private var liveModel = LiveViewModel()
    @StateObject private var seasonModel = SeasonViewModel()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(liveModel)
                .environmentObject(seasonModel)
                .preferredColorScheme(.dark)
                .tint(.redline)
        }
        .onChange(of: scenePhase) { phase in
            switch phase {
            case .active:
                liveModel.startPolling()
                seasonModel.loadIfNeeded()
            case .background:
                liveModel.stopPolling()
            default:
                break
            }
        }
    }
}

struct ContentView: View {
    @EnvironmentObject private var liveModel: LiveViewModel
    @EnvironmentObject private var seasonModel: SeasonViewModel

    var body: some View {
        TabView {
            LiveView()
                .tabItem { Label("直播", systemImage: "antenna.radiowaves.left.and.right") }
            CalendarView()
                .tabItem { Label("赛程", systemImage: "calendar") }
            StandingsView()
                .tabItem { Label("积分", systemImage: "trophy") }
        }
        .background(Color.carbon)
        .task { await liveModel.start() }
        .task { seasonModel.loadIfNeeded() }
    }
}
