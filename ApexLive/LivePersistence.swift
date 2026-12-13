import Foundation

struct LiveSnapshot: Codable {
    static let currentVersion = 5

    let version: Int
    let session: OpenF1Session
    let sessions: [OpenF1Session]
    let meetings: [OpenF1Meeting]
    let meeting: OpenF1Meeting?
    let rows: [LeaderboardEntry]
    let messages: [RaceControlMessage]
    let weather: WeatherSample?
    let intervals: [IntervalUpdate]
    let laps: [LapUpdate]
    let lastUpdated: Date
    let lastDataDate: Date?
    let teamRadio: [TeamRadioMessage]?
    let positions: [PositionUpdate]?

    init(
        session: OpenF1Session, sessions: [OpenF1Session], meetings: [OpenF1Meeting] = [], meeting: OpenF1Meeting? = nil, rows: [LeaderboardEntry],
        messages: [RaceControlMessage], weather: WeatherSample?,
        intervals: [IntervalUpdate], laps: [LapUpdate],
        lastUpdated: Date, lastDataDate: Date?, teamRadio: [TeamRadioMessage]? = nil, positions: [PositionUpdate]? = nil
    ) {
        version = Self.currentVersion
        self.session = session
        self.sessions = sessions
        self.meetings = meetings
        self.meeting = meeting
        self.rows = rows
        self.messages = messages
        self.weather = weather
        self.intervals = intervals
        self.laps = laps
        self.lastUpdated = lastUpdated
        self.lastDataDate = lastDataDate
        self.teamRadio = teamRadio
        self.positions = positions
    }
}

actor LiveCacheStore {
    private let fileURL: URL

    init(fileURL: URL? = nil) {
        if let fileURL {
            self.fileURL = fileURL
        } else {
            let manager = FileManager.default
            let legacy = manager.urls(for: .cachesDirectory, in: .userDomainMask)[0]
                .appendingPathComponent("apex-live-snapshot-v1.json")
            let shared = manager.containerURL(forSecurityApplicationGroupIdentifier: "group.com.minis.apexlive")
            let directory = shared ?? legacy.deletingLastPathComponent()
            self.fileURL = directory.appendingPathComponent("apex-live-snapshot-v1.json")
            if shared != nil, !manager.fileExists(atPath: self.fileURL.path),
               manager.fileExists(atPath: legacy.path) {
                try? manager.createDirectory(at: directory, withIntermediateDirectories: true)
                try? manager.copyItem(at: legacy, to: self.fileURL)
            }
        }
    }

    func load() -> LiveSnapshot? {
        guard let data = try? Data(contentsOf: fileURL),
              let snapshot = try? APIClient.decoder.decode(LiveSnapshot.self, from: data),
              snapshot.version == LiveSnapshot.currentVersion else { return nil }
        return snapshot
    }

    func save(_ snapshot: LiveSnapshot) throws {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        let data = try encoder.encode(snapshot)
        let directory = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try data.write(to: fileURL, options: .atomic)
    }

    func clear() {
        try? FileManager.default.removeItem(at: fileURL)
    }
}
