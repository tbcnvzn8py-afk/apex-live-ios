import SwiftUI

struct LiveView: View {
    @EnvironmentObject private var model: LiveViewModel
    @EnvironmentObject private var seasonModel: SeasonViewModel
    @State private var selectedEntry: LeaderboardEntry?
    @State private var showSettings = false
    @State private var page = 2
    @State private var searchText = ""
    @State private var favoritesOnly = false

    private var matchingRace: Race? {
        guard let weekend = model.currentWeekend else { return nil }
        return RaceMatching.race(for: weekend, in: seasonModel.races)
    }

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
                    if let weekend = model.currentWeekend {
                        WeekendHeader(
                            weekend: weekend, weekends: model.weekends, meeting: model.meeting,
                            weather: model.weather, onSelect: model.selectWeekend
                        )
                        .padding(.horizontal, 16).padding(.top, 8)
                    }

                    if let error = model.errorMessage {
                        ErrorBanner(message: error) { Task { await model.refresh() } }
                            .padding(.horizontal, 16).padding(.top, 12)
                    }

                    Picker("直播内容", selection: $page) {
                        Text("计时").tag(0)
                        Text("结果").tag(2)
                        Text("赛会").tag(1)
                        Text("TR").tag(3)
                        Text("地图").tag(4)
                    }
                    .pickerStyle(.segmented)
                    .padding(16)

                    if page == 0 {
                        leaderboard
                    } else if page == 1 {
                        RaceControlList(
                            messages: model.messages, drivers: model.rows.map(\.driver),
                            sessions: model.currentWeekend?.sessions ?? []
                        )
                    } else if page == 2 {
                        WeekendResultsView(race: matchingRace, sessions: model.currentWeekend?.sessions ?? [])
                    } else if page == 3 {
                        TeamRadioList(messages: model.teamRadio, drivers: model.rows.map(\.driver))
                    } else if let session = model.session {
                        TrackPositionView(session: session, rows: model.rows)
                    } else {
                        EmptyState(title: "暂无赛道位置", message: "场次加载后即可查看公开坐标地图。")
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
            .onChange(of: model.session?.sessionKey) { _ in
                page = model.session?.isLive() == true ? 0 : 2
            }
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
                    Text("头车 / 前车")
                }
                .font(.caption).foregroundStyle(Color.pitGrey)
                .padding(.horizontal, 16).padding(.bottom, 8)

                LazyVStack(spacing: 0) {
                    ForEach(visibleRows) { entry in
                        Button { selectedEntry = entry } label: {
                            LeaderboardRow(
                            entry: entry, isFavorite: model.isFavorite(entry.driver.driverNumber),
                            warningCount: model.warningSummaries[entry.driver.driverNumber]?.warningTotal ?? 0,
                            investigationCount: model.warningSummaries[entry.driver.driverNumber]?.investigations ?? 0,
                            penaltyCount: model.warningSummaries[entry.driver.driverNumber]?.penalties ?? 0,
                            deletedLapCount: model.warningSummaries[entry.driver.driverNumber]?.deletedLaps ?? 0
                        )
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

struct WeekendHeader: View {
    let weekend: RaceWeekend
    let weekends: [RaceWeekend]
    let meeting: OpenF1Meeting?
    let weather: WeatherSample?
    let onSelect: (RaceWeekend) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(weekend.circuitChineseName)
                        .font(.subheadline.weight(.semibold)).foregroundStyle(Color.pitGrey)
                    Text(weekend.dateRangeText)
                        .font(.headline).foregroundStyle(Color.timingWhite)
                }
                Spacer()
                StatusPill(text: weekend.status(), isLive: weekend.isLive)
            }

            Text(weekend.title)
                .font(.system(size: 26, weight: .bold, design: .rounded))
                .foregroundStyle(Color.timingWhite)
                .minimumScaleFactor(0.8).lineLimit(2)

            if weekend.isLive, let session = weekend.representativeSession {
                Label("当前：\(session.localizedName)", systemImage: "flag.checkered")
                    .font(.subheadline.weight(.semibold)).foregroundStyle(Color.redline)
            } else {
                Label(weekend.isFinished ? "完整比赛周结果" : "练习、排位与正赛安排", systemImage: "calendar")
                    .font(.subheadline).foregroundStyle(Color.pitGrey)
            }

            if let weather {
                HStack(spacing: 14) {
                    Label("\(Int(weather.trackTemperature.rounded()))°C 赛道", systemImage: "thermometer.medium")
                    Label(weather.rainfall > 0 ? "有雨" : "干地", systemImage: weather.rainfall > 0 ? "cloud.rain.fill" : "sun.max.fill")
                }
                .font(.caption).foregroundStyle(Color.pitGrey)
            }

            Menu {
                ForEach(weekends.prefix(30)) { item in
                    Button { onSelect(item) } label: {
                        Label("\(item.title) · \(item.dateRangeText)", systemImage: item.id == weekend.id ? "checkmark" : "flag.checkered")
                    }
                }
            } label: {
                HStack {
                    Text("切换比赛周")
                    Spacer()
                    Text(weekend.dateRangeText)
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
                    TrackMapView(circuitName: weekend.circuitName, remoteURL: meeting?.circuitImage)
                        .frame(width: 185, height: 125)
                        .blendMode(.screen).opacity(0.30)
                }
                .padding(.leading, 150)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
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
