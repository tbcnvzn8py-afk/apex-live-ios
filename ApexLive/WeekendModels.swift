import Foundation

struct RaceWeekend: Identifiable, Hashable {
    let meeting: OpenF1Meeting?
    let sessions: [OpenF1Session]

    init(meeting: OpenF1Meeting?, sessions: [OpenF1Session]) {
        self.meeting = meeting
        self.sessions = sessions.sorted { $0.dateStart < $1.dateStart }
    }

    var id: Int { meeting?.meetingKey ?? sessions.first?.meetingKey ?? 0 }
    var isTesting: Bool {
        if meeting?.meetingName.uppercased().contains("TESTING") == true { return true }
        return sessions.contains { $0.sessionName.hasPrefix("Day ") }
            && !sessions.contains { $0.sessionName == "Race" || $0.sessionName == "Qualifying" }
    }
    var title: String {
        if isTesting { return "\(circuitChineseName)季前测试" }
        if let name = meeting?.meetingName { return F1Localization.grandPrix(name) }
        return (sessions.first?.countryChinese ?? "F1") + "大奖赛"
    }
    var year: Int { sessions.first?.year ?? 0 }
    var circuitName: String { meeting?.circuitShortName ?? sessions.first?.circuitShortName ?? "" }
    var circuitChineseName: String { F1Localization.circuit(circuitName) }
    var dateStart: Date { sessions.map(\.dateStart).min() ?? .distantPast }
    var dateEnd: Date { sessions.map(\.dateEnd).max() ?? .distantFuture }
    var dateRangeText: String { TimingFormat.weekendRange(start: dateStart, end: dateEnd) }
    var isLive: Bool { sessions.contains { $0.isLive() } }
    var isFinished: Bool { Date() > dateEnd }

    var representativeSession: OpenF1Session? {
        let now = Date()
        if let current = sessions.first(where: { $0.dateEnd >= now }) { return current }
        return sessions.last(where: { $0.sessionName == "Race" }) ?? sessions.last
    }

    func status() -> String {
        if isLive { return "LIVE 直播中" }
        return isFinished ? "已结束" : "即将开始"
    }
}

struct ResultTime: Codable, Hashable {
    let millis: String?
    let time: String
}

struct FastestLap: Codable, Hashable {
    let rank: String?
    let lap: String?
    let Time: ResultTime?
}

struct RaceResult: Identifiable, Codable, Hashable {
    let number: String?
    let position: String
    let positionText: String?
    let points: String
    let Driver: SeasonDriver
    let Constructor: Constructor
    let grid: String?
    let laps: String?
    let status: String?
    let Time: ResultTime?
    let FastestLap: FastestLap?

    var id: String { Driver.driverId }
    var displayPosition: String { positionText ?? position }
    var resultText: String { Time?.time ?? F1Localization.resultStatus(status) }
}

struct QualifyingResult: Identifiable, Codable, Hashable {
    let number: String?
    let position: String
    let Driver: SeasonDriver
    let Constructor: Constructor
    let Q1: String?
    let Q2: String?
    let Q3: String?
    var id: String { Driver.driverId }
}

struct RaceResultsResponse: Decodable {
    struct Data: Decodable {
        struct Table: Decodable { let Races: [Race] }
        struct Race: Decodable { let Results: [RaceResult] }
        let RaceTable: Table
    }
    let MRData: Data
}

struct QualifyingResultsResponse: Decodable {
    struct Data: Decodable {
        struct Table: Decodable { let Races: [Race] }
        struct Race: Decodable { let QualifyingResults: [QualifyingResult] }
        let RaceTable: Table
    }
    let MRData: Data
}

struct SprintResultsResponse: Decodable {
    struct Data: Decodable {
        struct Table: Decodable { let Races: [Race] }
        struct Race: Decodable { let SprintResults: [RaceResult] }
        let RaceTable: Table
    }
    let MRData: Data
}
