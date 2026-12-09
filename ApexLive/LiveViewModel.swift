import Foundation

@MainActor
final class LiveViewModel: ObservableObject {
    @Published private(set) var sessions: [OpenF1Session] = []
    @Published private(set) var session: OpenF1Session?
    @Published private(set) var rows: [LeaderboardEntry] = []
    @Published private(set) var messages: [RaceControlMessage] = []
    @Published private(set) var weather: WeatherSample?
    @Published private(set) var isLoading = false
    @Published private(set) var isRefreshing = false
    @Published private(set) var lastUpdated: Date?
    @Published var errorMessage: String?
    @Published var autoRefresh = true {
        didSet { autoRefresh ? startPolling() : stopPolling() }
    }

    private let client = APIClient()
    private var hasStarted = false
    private var pollTask: Task<Void, Never>?
    private var pendingRefresh = false
    private var intervalCache = [Int: IntervalUpdate]()
    private var lapCache = [Int: LapUpdate]()
    private var lastIntervalDate: Date?
    private var lastLapDate: Date?

    func start() async {
        guard !hasStarted else { return }
        hasStarted = true
        isLoading = true
        defer { isLoading = false }
        do {
            async let latest: [OpenF1Session] = client.openF1("sessions", query: [URLQueryItem(name: "session_key", value: "latest")])
            async let season: [OpenF1Session] = client.openF1("sessions", query: [URLQueryItem(name: "year", value: String(Calendar.current.component(.year, from: Date())))])
            let (latestData, seasonData) = try await (latest, season)
            sessions = seasonData.filter { $0.isCancelled != true }.sorted { $0.dateStart > $1.dateStart }
            session = latestData.first ?? sessions.first
            resetCache()
            await refresh()
            startPolling()
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func select(_ newSession: OpenF1Session) {
        guard newSession.sessionKey != session?.sessionKey else { return }
        session = newSession
        rows = []
        messages = []
        weather = nil
        lastUpdated = nil
        resetCache()
        Task { await refresh() }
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
            async let controlData: [RaceControlMessage]? = try? await client.openF1("race_control", query: OpenF1Query.session(key))
            async let weatherData: [WeatherSample]? = try? await client.openF1("weather", query: OpenF1Query.session(key))

            let (drivers, positions, newIntervals, newLaps, stints) = try await (driverData, positionData, intervalData, lapData, stintData)
            let controls = await controlData
            let weatherSamples = await weatherData
            guard session?.sessionKey == key else { return }

            mergeIntervals(newIntervals)
            mergeLaps(newLaps)
            rows = TimingEngine.build(
                drivers: drivers, positions: positions,
                intervals: Array(intervalCache.values), laps: Array(lapCache.values), stints: stints
            )
            messages = Array((controls ?? []).sorted { $0.date > $1.date }.prefix(80))
            weather = weatherSamples?.max(by: { $0.date < $1.date })
            lastUpdated = Date()
            errorMessage = nil
        } catch {
            guard session?.sessionKey == key else { return }
            errorMessage = error.localizedDescription
        }
    }

    func startPolling() {
        guard autoRefresh, pollTask == nil else { return }
        pollTask = Task { @MainActor in
            while !Task.isCancelled {
                let seconds: UInt64 = session?.isLive() == true ? 6 : 60
                try? await Task.sleep(nanoseconds: seconds * 1_000_000_000)
                if !Task.isCancelled, hasStarted { await refresh() }
            }
        }
    }

    func stopPolling() {
        pollTask?.cancel()
        pollTask = nil
    }

    private func resetCache() {
        intervalCache.removeAll()
        lapCache.removeAll()
        lastIntervalDate = nil
        lastLapDate = nil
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
