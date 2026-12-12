import Foundation

@MainActor
final class TrackPositionViewModel: ObservableObject {
    @Published private(set) var locations: [LocationUpdate] = []
    @Published private(set) var outline: [LocationUpdate] = []
    @Published private(set) var isLoading = false
    @Published private(set) var lastUpdated: Date?
    @Published var errorMessage: String?

    private let client = APIClient()
    private var session: OpenF1Session?
    private var rows: [LeaderboardEntry] = []
    private var latestLocations: [Int: LocationUpdate] = [:]
    private var pollTask: Task<Void, Never>?

    func start(session: OpenF1Session, rows: [LeaderboardEntry]) {
        if self.session?.sessionKey != session.sessionKey {
            latestLocations = [:]
            locations = []
            outline = []
            lastUpdated = nil
        }
        self.session = session
        self.rows = rows
        pollTask?.cancel()
        Task { await refresh() }
        guard session.isLive() else { return }
        pollTask = Task { @MainActor in
            while !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 5_000_000_000)
                if !Task.isCancelled { await refresh() }
            }
        }
    }

    func stop() {
        pollTask?.cancel()
        pollTask = nil
    }

    func refresh() async {
        guard let session, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        let key = session.sessionKey
        let reference = session.isLive() ? Date() : session.dateEnd
        let start = lastUpdated?.addingTimeInterval(-1) ?? reference.addingTimeInterval(-12)
        var query = OpenF1Query.since("date", start, sessionKey: key)
        query.append(URLQueryItem(name: "date<=", value: Self.format(reference)))
        do {
            let updates: [LocationUpdate] = try await client.openF1("location", query: query)
            guard self.session?.sessionKey == key else { return }
            for update in updates {
                if let old = latestLocations[update.driverNumber], old.date > update.date { continue }
                latestLocations[update.driverNumber] = update
            }
            locations = latestLocations.values.sorted { $0.driverNumber < $1.driverNumber }
            lastUpdated = updates.map(\.date).max() ?? lastUpdated
            if outline.isEmpty { await loadOutline() }
            errorMessage = locations.isEmpty ? "当前时段没有公开赛道坐标，请稍后重试。" : nil
        } catch {
            errorMessage = "赛道位置更新失败，保留上次数据。"
        }
    }

    private func loadOutline() async {
        guard let session else { return }
        let candidates = rows.compactMap { row -> (LapUpdate, OpenF1Driver)? in
            guard let lap = row.lap, lap.dateStart != nil, lap.lapDuration != nil else { return nil }
            return (lap, row.driver)
        }
        guard let candidate = candidates.max(by: { $0.0.lapNumber < $1.0.lapNumber }),
              let start = candidate.0.dateStart,
              let duration = candidate.0.lapDuration else { return }
        let end = start.addingTimeInterval(duration)
        var query = OpenF1Query.since("date", start, sessionKey: session.sessionKey)
        query.append(URLQueryItem(name: "driver_number", value: String(candidate.1.driverNumber)))
        query.append(URLQueryItem(name: "date<=", value: Self.format(end)))
        guard let values: [LocationUpdate] = try? await client.openF1("location", query: query), values.count > 5 else { return }
        let strideBy = max(1, values.count / 240)
        outline = Swift.stride(from: 0, to: values.count, by: strideBy).map { values[$0] }
    }

    private static func format(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return formatter.string(from: date)
    }
}
