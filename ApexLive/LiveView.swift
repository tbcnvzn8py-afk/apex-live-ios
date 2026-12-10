import SwiftUI

struct LiveView: View {
    @EnvironmentObject private var model: LiveViewModel
    @State private var selectedEntry: LeaderboardEntry?
    @State private var showSettings = false
    @State private var page = 0
    @State private var searchText = ""
    @State private var favoritesOnly = false

    private var visibleRows: [LeaderboardEntry] {
        TimingEngine.filter(
            model.rows, query: searchText,
            favoritesOnly: favoritesOnly, favorites: model.favoriteNumbers
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 0, pinnedViews: []) {
                    if let session = model.session {
                        SessionHeader(
                            session: session, sessions: model.sessions, meeting: model.meeting,
                            weather: model.weather, onSelect: model.select
                        )
                        .padding(.horizontal, 16).padding(.top, 8)
                    }

                    if let error = model.errorMessage {
                        ErrorBanner(message: error) { Task { await model.refresh() } }
                            .padding(.horizontal, 16).padding(.top, 12)
                    }

                    Picker("直播内容", selection: $page) {
                        Text("实时排名").tag(0)
                        Text("赛会消息").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(16)

                    if page == 0 {
                        leaderboard
                    } else {
                        RaceControlList(messages: model.messages, drivers: model.rows.map(\.driver))
                    }

                    DataFooter(
                        lastUpdated: model.lastUpdated, lastDataDate: model.lastDataDate,
                        isRefreshing: model.isRefreshing, autoRefresh: model.autoRefresh
                    )
                        .padding(.vertical, 20)
                }
            }
            .background(Color.carbon.ignoresSafeArea())
            .navigationTitle("Apex Live")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(Color.carbon, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showSettings = true } label: {
                        Image(systemName: "slider.horizontal.3")
                    }
                    .accessibilityLabel("设置")
                }
            }
            .refreshable { await model.refresh() }
            .sheet(item: $selectedEntry) { entry in
                DriverDetailView(entry: entry, sessionName: model.session?.localizedName ?? "")
                    .environmentObject(model)
            }
            .sheet(isPresented: $showSettings) { SettingsView().environmentObject(model) }
        }
    }

    @ViewBuilder
    private var leaderboard: some View {
        if model.isLoading && model.rows.isEmpty {
            VStack(spacing: 14) {
                ProgressView().tint(.redline)
                Text("正在接入计时数据…").foregroundStyle(Color.pitGrey)
            }
            .padding(60)
        } else if model.rows.isEmpty {
            EmptyState(
                title: model.session == nil ? "暂时无法连接" : "这场还没有计时数据",
                message: model.session == nil ? "检查网络后重新加载，赛程和积分仍可独立浏览。" : "比赛开始后，排名会自动出现在这里。",
                action: { Task { await model.refresh() } }
            )
        } else {
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass").foregroundStyle(Color.pitGrey)
                TextField("车手、车队或编号", text: $searchText)
                    .autocorrectionDisabled().textInputAutocapitalization(.never)
                    .submitLabel(.search)
                if !searchText.isEmpty {
                    Button { searchText = "" } label: {
                        Image(systemName: "xmark.circle.fill").foregroundStyle(Color.pitGrey)
                    }
                    .accessibilityLabel("清除搜索")
                }
                Button { favoritesOnly.toggle() } label: {
                    Image(systemName: favoritesOnly ? "star.fill" : "star")
                        .foregroundStyle(favoritesOnly ? Color.redline : Color.pitGrey)
                        .frame(width: 32, height: 32)
                }
                .accessibilityLabel(favoritesOnly ? "显示全部车手" : "只看关注车手")
            }
            .padding(.horizontal, 10)
            .background(Color.rubber, in: RoundedRectangle(cornerRadius: 10))
            .padding(.horizontal, 16).padding(.bottom, 12)

            if visibleRows.isEmpty {
                EmptyState(
                    title: "没有匹配的车手",
                    message: favoritesOnly && model.favoriteNumbers.isEmpty ? "打开车手详情，点星标即可加入关注。" : "试试车手缩写、车队名称或清空搜索。"
                )
                Button("清除筛选") { searchText = ""; favoritesOnly = false }
                    .buttonStyle(.bordered).padding(.bottom, 16)
            } else {
                HStack {
                    Text("名次 / 车手 · \(visibleRows.count) 台")
                    Spacer()
                    Text("与领跑者差距")
                }
                .font(.caption).foregroundStyle(Color.pitGrey)
                .padding(.horizontal, 16).padding(.bottom, 8)

                LazyVStack(spacing: 0) {
                    ForEach(visibleRows) { entry in
                        Button { selectedEntry = entry } label: {
                            LeaderboardRow(entry: entry, isFavorite: model.isFavorite(entry.driver.driverNumber))
                        }
                        .buttonStyle(.plain)
                        Divider().overlay(Color.white.opacity(0.07)).padding(.leading, 76)
                    }
                }
                .background(Color.rubber.opacity(0.42))
            }
        }
    }
}

struct SessionHeader: View {
    let session: OpenF1Session
    let sessions: [OpenF1Session]
    let meeting: OpenF1Meeting?
    let weather: WeatherSample?
    let onSelect: (OpenF1Session) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 15) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(session.countryChinese)
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Color.pitGrey)
                    Text(session.circuitChineseName)
                        .font(.headline).foregroundStyle(Color.timingWhite)
                }
                Spacer()
                StatusPill(text: session.status(), isLive: session.isLive())
            }

            Text(session.localizedName)
                .font(.system(size: 36, weight: .black, design: .rounded))
                .foregroundStyle(Color.timingWhite)

            HStack(spacing: 14) {
                Label(TimingFormat.shortDate(session.dateStart), systemImage: "clock")
                if let weather {
                    Label("\(Int(weather.trackTemperature.rounded()))°C", systemImage: "thermometer.medium")
                    Label(weather.rainfall > 0 ? "有雨" : "干地", systemImage: weather.rainfall > 0 ? "cloud.rain.fill" : "sun.max.fill")
                }
            }
            .font(.caption).foregroundStyle(Color.pitGrey)

            Menu {
                ForEach(sessions.prefix(35)) { item in
                    Button {
                        onSelect(item)
                    } label: {
                        Label("\(item.countryChinese) · \(item.localizedName)", systemImage: item.sessionKey == session.sessionKey ? "checkmark" : "flag.checkered")
                    }
                }
            } label: {
                HStack {
                    Text(sessions.isEmpty ? "最近一场" : "切换场次")
                    Spacer()
                    Text("\(session.year) · \(session.location)")
                    Image(systemName: "chevron.up.chevron.down")
                }
                .font(.subheadline).foregroundStyle(Color.timingWhite)
                .padding(12).background(Color.white.opacity(0.06), in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(18)
        .background {
            ZStack {
                Color.rubber
                HStack {
                    Spacer()
                    TrackMapView(circuitName: session.circuitShortName, remoteURL: meeting?.circuitImage)
                        .frame(width: 185, height: 125)
                        .blendMode(.screen).opacity(0.34)
                }
                .padding(.leading, 150)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct ApexTrackLines: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY * 0.75))
        path.addCurve(
            to: CGPoint(x: rect.maxX, y: rect.minY + 8),
            control1: CGPoint(x: rect.maxX * 0.70, y: rect.maxY),
            control2: CGPoint(x: rect.maxX * 0.35, y: rect.minY + 10)
        )
        return path
    }
}
