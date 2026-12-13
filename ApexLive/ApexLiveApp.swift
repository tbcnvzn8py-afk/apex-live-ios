import SwiftUI

@main
struct ApexLiveApp: App {
    @StateObject private var liveModel: LiveViewModel
    @StateObject private var seasonModel: SeasonViewModel
    @Environment(\.scenePhase) private var scenePhase

    init() {
        #if DEBUG
        if UITestMode.enabled {
            _liveModel = StateObject(wrappedValue: LiveViewModel.mock())
            _seasonModel = StateObject(wrappedValue: SeasonViewModel.mock())
            return
        }
        #endif
        _liveModel = StateObject(wrappedValue: LiveViewModel())
        _seasonModel = StateObject(wrappedValue: SeasonViewModel())
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(liveModel)
                .environmentObject(seasonModel)
                .preferredColorScheme(.dark)
                .tint(.redline)
        }
        .onChange(of: scenePhase) { phase in
            guard !UITestMode.enabled else { return }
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
            UnifiedCalendarView()
                .tabItem { Label("赛程", systemImage: "calendar") }
            StandingsView()
                .tabItem { Label("积分", systemImage: "trophy") }
        }
        .background(Color.carbon)
        .task {
            guard !UITestMode.enabled else { return }
            await liveModel.start()
        }
        .task {
            guard !UITestMode.enabled else { return }
            seasonModel.loadIfNeeded()
        }
    }
}
