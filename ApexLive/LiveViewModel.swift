import Foundation

@MainActor
final class LiveViewModel: ObservableObject {
    @Published private(set) var sessions: [OpenF1Session] = []
    @Published private(set) var meetings: [OpenF1Meeting] = []
    @Published private(set) var weekends: [RaceWeekend] = []
    @Published private(set) var session: OpenF1Session?
    @Published private(set) var meeting: OpenF1Meeting?

    var currentWeekend: RaceWeekend? {
        if let weekend = weekends.first(where: { $0.id == session?.meetingKey }) { return weekend }
        guard let session else { return nil }
        return RaceWeekend(meeting: meeting, sessions: sessions.filter { $0.meetingKey == session.meetingKey })
    }
    @Published private(set) var rows: [LeaderboardEntry] = []
    @Published private(set) var messages: [RaceControlMessage] = []
    @Published private(set) var teamRadio: [TeamRadioMessage] = []
    @Published private(set) var weather: WeatherSample?
    @Published private(set) var isLoading = false
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var lastDataDate: Date?
    @Published private(set) var favoriteNumbers: Set<Int>
    @Published var errorMessage: String?
    @Published var autoRefresh: Bool {
        didSet {
            defaults.set(autoRefresh, forKey: "live.autoRefresh")
            autoRefresh ? startPolling() : stopPolling()
        }
    }
    @Published var liveRefreshInterval: Int {
        didSet {
            defaults.set(liveRefreshInterval, forKey: "live.refreshInterval")
            stopPolling()
            startPolling()
        }
    }

    @Published var liveActivityEnabled: Bool {
        didSet {
            defaults.set(liveActivityEnabled, forKey: "live.activityEnabled")
            Task { await syncLiveActivity() }
        }
    }
    @Published private(set) var liveActivityStatus: String?

    private let client = APIClient()
    private let defaults: UserDefaults
    private let cacheStore: LiveCacheStore
    private var hasStarted = false
    private var pollTask: Task<Void, Never>?
    private var pendingRefresh = false
    private var intervalCache = [Int: IntervalUpdate]()
    private var lapCache = [Int: LapUpdate]()
    private var lastIntervalDate: Date?
    private var lastLapDate: Date?

    init(defaults: UserDefaults = .standard, cacheStore: LiveCacheStore = LiveCacheStore()) {
        self.defaults = defaults
        self.cacheStore = cacheStore
        autoRefresh = defaults.object(forKey: "live.autoRefresh") as? Bool ?? true
        let savedInterval = defaults.integer(forKey: "live.refreshInterval")
        liveRefreshInterval = [5, 10, 20].contains(savedInterval) ? savedInterval : 10
        favoriteNumbers = Set(defaults.array(forKey: "live.favoriteDrivers") as? [Int] ?? [])
        liveActivityEnabled = defaults.object(forKey: "live.activityEnabled") as? Bool ?? false
    }

    func start() async {
        guard !hasStarted else { return }
        hasStarted = true
        isLoading = rows.isEmpty
        defer { isLoading = false }

        if let snapshot = await cacheStore.load() {
            restore(snapshot)
            await syncLiveActivity()
        }
        do {
            async let latest: [OpenF1Session] = client.openF1("sessions", query: [URLQueryItem(name: "session_key", value: "latest")])
            async let season: [OpenF1Session] = client.openF1("sessions", query: [URLQueryItem(name: "year", value: String(Calendar.current.component(.year, from: Date())))])
            async let meetingList: [OpenF1Meeting]? = try? await client.openF1("meetings", query: [URLQueryItem(name: "year", value: String(Calendar.current.component(.year, from: Date())))])
            let (latestData, seasonData, meetingListData) = try await (latest, season, meetingList)
            var available = seasonData.filter { $0.isCancelled != true }
            if available.isEmpty {
                let previousYear = Calendar.current.component(.year, from: Date()) - 1
                let previous: [OpenF1Session] = try await client.openF1("sessions", query: [URLQueryItem(name: "year", value: String(previousYear))])
                available = previous.filter { $0.isCancelled != true }
            }
            sessions = available.sorted { $0.dateStart > $1.dateStart }
            meetings = meetingListData ?? meetings
            rebuildWeekends()
            let preferredKey = session?.sessionKey
            let chosen = sessions.first(where: { $0.sessionKey == preferredKey }) ?? latestData.first ?? sessions.first ?? session
            if chosen?.sessionKey != session?.sessionKey {
                clearContent()
                resetCache()
            }
            session = chosen
            await refresh()
            startPolling()
        } catch {
            errorMessage = rows.isEmpty ? error.localizedDescription : "网络连接失败，正在显示离线数据。"
        }
    }

    func select(_ newSession: OpenF1Session) {
        guard newSession.sessionKey != session?.sessionKey else { return }
        session = newSession
        clearContent()
        resetCache()
        Task { await refresh() }
    }

    func selectWeekend(_ weekend: RaceWeekend) {
        guard let selected = weekend.representativeSession else { return }
        select(selected)
    }

    func refresh() async {
        guard let current = session else { return }
        guard !isRefreshing else { pendingRefresh = true; return }
        isRefreshing = true
        let key = current.sessionKey
        defer {
            isRefreshing = false
            if pendingRefresh {
                pendingRefresh = false
                Task { await self.refresh() }
            }
        }

        if current.isLive(), let lastUpdated, Date().timeIntervalSince(lastUpdated) > 120 {
            resetCache()
        }
        let reference = min(max(Date(), current.dateStart), current.dateEnd)
        let initialStart = max(current.dateStart, reference.addingTimeInterval(-600))
        let intervalStart = lastIntervalDate?.addingTimeInterval(-2) ?? initialStart
        let lapStart = lastLapDate?.addingTimeInterval(-2) ?? initialStart

        do {
            async let driverData: [OpenF1Driver] = client.openF1("drivers", query: OpenF1Query.session(key))
            async let positionData: [PositionUpdate] = client.openF1("position", query: OpenF1Query.session(key))
            async let intervalData: [IntervalUpdate] = client.openF1("intervals", query: OpenF1Query.since("date", intervalStart, sessionKey: key))
            async let lapData: [LapUpdate] = client.openF1("laps", query: OpenF1Query.since("date_start", lapStart, sessionKey: key))
            async let stintData: [Stint] = client.openF1("stints", query: OpenF1Query.session(key))
            async let controlData: [RaceControlMessage]? = try? await client.openF1("race_control", query: [URLQueryItem(name: "meeting_key", value: String(current.meetingKey))])
            async let radioData: [TeamRadioMessage]? = try? await client.openF1("team_radio", query: OpenF1Query.session(key))
            async let weatherData: [WeatherSample]? = try? await client.openF1("weather", query: OpenF1Query.session(key))
            async let meetingData: [OpenF1Meeting]? = try? await client.openF1("meetings", query: [URLQueryItem(name: "meeting_key", value: String(current.meetingKey))])

            let controls = await controlData
            let radioMessages = await radioData
            let weatherSamples = await weatherData
            let meetingResults = await meetingData
            guard session?.sessionKey == key else { return }

            if let controls {
                messages = controls.sorted { $0.date > $1.date }
                if lastUpdated == nil { lastUpdated = Date() }
            }
            if let radioMessages {
                teamRadio = radioMessages.sorted { $0.date > $1.date }
                if lastUpdated == nil { lastUpdated = Date() }
            }
            if let latestWeather = weatherSamples?.max(by: { $0.date < $1.date }) {
                weather = latestWeather
            }
            if let latestMeeting = meetingResults?.first {
                meeting = latestMeeting
                if !meetings.contains(where: { $0.meetingKey == latestMeeting.meetingKey }) {
                    meetings.append(latestMeeting)
                }
                rebuildWeekends()
            }

            let (drivers, positions, newIntervals, newLaps, stints) = try await (driverData, positionData, intervalData, lapData, stintData)
            mergeIntervals(newIntervals)
            mergeLaps(newLaps)
            rows = TimingEngine.build(
                drivers: drivers, positions: positions,
                intervals: Array(intervalCache.values), laps: Array(lapCache.values), stints: stints
            )
            lastUpdated = Date()
            lastDataDate = [positions.map(\.date).max(), lastIntervalDate, lastLapDate]
                .compactMap { $0 }.max()
            errorMessage = nil
            await syncLiveActivity()
            await persistSnapshot()
        } catch {
            guard session?.sessionKey == key else { return }
            await persistSnapshot()
            errorMessage = rows.isEmpty ? "计时数据暂不可用；已加载的比赛周消息仍可查看。" : "更新失败，继续显示上次成功数据。\(error.localizedDescription)"
        }
    }

    #if DEBUG
    static func mock() -> LiveViewModel {
        let model = LiveViewModel()
        model.hasStarted = true
        model.autoRefresh = false
        model.liveActivityEnabled = false
        model.favoriteNumbers = []
        model.sessions = UITestData.sessions
        model.meetings = [UITestData.meeting]
        model.weekends = [RaceWeekend(meeting: UITestData.meeting, sessions: UITestData.sessions)]
        model.session = UITestData.sessions.last
        model.meeting = UITestData.meeting
        model.rows = UITestData.liveRows
        model.messages = UITestData.messages
        model.weather = UITestData.weather
        model.lastUpdated = Date()
        model.lastDataDate = Date()
        return model
    }
    #endif

    func toggleFavorite(_ driverNumber: Int) {
        if favoriteNumbers.contains(driverNumber) {
            favoriteNumbers.remove(driverNumber)
        } else {
            favoriteNumbers.insert(driverNumber)
        }
        defaults.set(favoriteNumbers.sorted(), forKey: "live.favoriteDrivers")
    }

    func isFavorite(_ driverNumber: Int) -> Bool {
        favoriteNumbers.contains(driverNumber)
    }

    func clearOfflineCache() {
        Task { await cacheStore.clear() }
    }

    func startPolling() {
        guard autoRefresh, pollTask == nil else { return }
        pollTask = Task { @MainActor in
            while !Task.isCancelled {
                let seconds = UInt64(session?.isLive() == true ? liveRefreshInterval : 300)
                try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
                if !Task.isCancelled, hasStarted { await refresh() }
            }
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
    }

    private func rebuildWeekends() {
        let grouped = Dictionary(grouping: sessions, by: \.meetingKey)
        weekends = grouped.map { key, sessionList in
            let info = meetings.first(where: { $0.meetingKey == key })
                ?? (meeting?.meetingKey == key ? meeting : nil)
            return RaceWeekend(meeting: info, sessions: sessionList)
        }
        .sorted { $0.dateStart > $1.dateStart }
    }

    private func clearContent() {
        meeting = nil
        rows = []
        messages = []
        teamRadio = []
        weather = nil
        lastUpdated = nil
        lastDataDate = nil
        errorMessage = nil
    }

    private func resetCache() {
        intervalCache.removeAll()
        lapCache.removeAll()
        lastIntervalDate = nil
        lastLapDate = nil
    }

    private func restore(_ snapshot: LiveSnapshot) {
        session = snapshot.session
        meeting = snapshot.meeting
        meetings = snapshot.meetings
        sessions = snapshot.sessions
        rebuildWeekends()
        rows = snapshot.rows
        messages = snapshot.messages
        teamRadio = snapshot.teamRadio ?? []
        weather = snapshot.weather
        lastUpdated = snapshot.lastUpdated
        lastDataDate = snapshot.lastDataDate
        intervalCache = Dictionary(uniqueKeysWithValues: snapshot.intervals.map { ($0.driverNumber, $0) })
        lapCache = Dictionary(uniqueKeysWithValues: snapshot.laps.map { ($0.driverNumber, $0) })
        lastIntervalDate = intervalCache.values.map(\.date).max()
        lastLapDate = lapCache.values.compactMap(\.dateStart).max()
    }

    private func syncLiveActivity() async {
        guard #available(iOS 16.1, *) else {
            liveActivityStatus = "锁屏实时活动需要 iOS 16.1 或更高版本。"
            return
        }
        guard liveActivityEnabled else {
            await LiveActivityController.stop()
            liveActivityStatus = nil
            return
        }
        guard let session, !rows.isEmpty else {
            liveActivityStatus = "有计时数据后将自动开启实时活动。"
            return
        }
        liveActivityStatus = await LiveActivityController.sync(session: session, rows: rows)
    }

    private func persistSnapshot() async {
        guard let session, let lastUpdated else { return }
        let snapshot = LiveSnapshot(
            session: session, sessions: sessions, meetings: meetings, meeting: meeting, rows: rows, messages: messages,
            weather: weather, intervals: Array(intervalCache.values), laps: Array(lapCache.values),
            lastUpdated: lastUpdated, lastDataDate: lastDataDate, teamRadio: teamRadio
        )
        try? await cacheStore.save(snapshot)
    }

    private func mergeIntervals(_ values: [IntervalUpdate]) {
        for value in values {
            if let old = intervalCache[value.driverNumber], old.date > value.date { continue }
            intervalCache[value.driverNumber] = value
        }
        lastIntervalDate = intervalCache.values.map(\.date).max() ?? lastIntervalDate
    }

    private func mergeLaps(_ values: [LapUpdate]) {
        for value in values {
            let date = value.dateStart ?? .distantPast
            if let old = lapCache[value.driverNumber], (old.dateStart ?? .distantPast) > date { continue }
            lapCache[value.driverNumber] = value
        }
        lastLapDate = lapCache.values.compactMap(\.dateStart).max() ?? lastLapDate
    }
}
