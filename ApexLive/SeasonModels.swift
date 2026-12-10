import Foundation

struct EventTime: Codable, Hashable {
    let date: String
    let time: String?

    var value: Date? { Date.fromRace(date: date, time: time) }
}

struct CircuitLocation: Codable, Hashable {
    let locality: String
    let country: String
}

struct Circuit: Codable, Hashable {
    let circuitId: String
    let circuitName: String
    let Location: CircuitLocation

    enum CodingKeys: String, CodingKey {
        case circuitId, circuitName, Location
    }
    var chineseName: String { F1Localization.circuit(circuitName) }
}

struct Race: Identifiable, Codable, Hashable {
    let season: String
    let round: String
    let raceName: String
    let Circuit: Circuit
    let date: String
    let time: String?
    let FirstPractice: EventTime?
    let SecondPractice: EventTime?
    let ThirdPractice: EventTime?
    let Qualifying: EventTime?
    let Sprint: EventTime?
    let SprintQualifying: EventTime?

    var id: String { "\(season)-\(round)" }
    var startDate: Date? { Date.fromRace(date: date, time: time) }
    var estimatedEndDate: Date? { startDate?.addingTimeInterval(3 * 3600) }
    var hasSprint: Bool { Sprint != nil || SprintQualifying != nil }
    func isFinished(at date: Date = Date()) -> Bool {
        (estimatedEndDate ?? .distantFuture) < date
    }
    func isOngoing(at date: Date = Date()) -> Bool {
        guard let startDate else { return false }
        return startDate <= date && !isFinished(at: date)
    }
    var chineseName: String {
        let names = [
            "albert_park": "澳大利亚大奖赛", "shanghai": "中国大奖赛", "suzuka": "日本大奖赛",
            "bahrain": "巴林大奖赛", "jeddah": "沙特阿拉伯大奖赛", "miami": "迈阿密大奖赛",
            "imola": "艾米利亚-罗马涅大奖赛", "monaco": "摩纳哥大奖赛", "villeneuve": "加拿大大奖赛",
            "catalunya": "西班牙大奖赛", "red_bull_ring": "奥地利大奖赛", "silverstone": "英国大奖赛",
            "spa": "比利时大奖赛", "hungaroring": "匈牙利大奖赛", "zandvoort": "荷兰大奖赛",
            "monza": "意大利大奖赛", "madring": "马德里大奖赛", "madrid": "马德里大奖赛",
            "baku": "阿塞拜疆大奖赛", "sepang": "马来西亚大奖赛", "marina_bay": "新加坡大奖赛", "americas": "美国大奖赛",
            "rodriguez": "墨西哥大奖赛", "interlagos": "圣保罗大奖赛", "vegas": "拉斯维加斯大奖赛",
            "losail": "卡塔尔大奖赛", "yas_marina": "阿布扎比大奖赛"
        ]
        return names[Circuit.circuitId] ?? raceName
    }
    var sessions: [(String, EventTime)] {
        var result = [("一练", FirstPractice), ("二练", SecondPractice), ("三练", ThirdPractice),
                      ("冲刺排位", SprintQualifying), ("冲刺赛", Sprint), ("排位赛", Qualifying)]
        if startDate != nil { result.append(("正赛", EventTime(date: date, time: time))) }
        return result.compactMap { name, value in value.map { (name, $0) } }
            .sorted { ($0.1.value ?? .distantFuture) < ($1.1.value ?? .distantFuture) }
    }
}

struct SeasonDriver: Codable, Hashable {
    let driverId: String
    let permanentNumber: String?
    let code: String?
    let givenName: String
    let familyName: String
    let nationality: String

    var fullName: String { "\(givenName) \(familyName)" }
    var chineseName: String { F1Localization.driver(code) ?? fullName }
}

struct Constructor: Codable, Hashable {
    let constructorId: String
    let name: String
    let nationality: String
    var chineseName: String { F1Localization.team(name) }
}

struct DriverStanding: Identifiable, Codable, Hashable {
    let position: String
    let points: String
    let wins: String
    let Driver: SeasonDriver
    let Constructors: [Constructor]
    var id: String { Driver.driverId }
}

struct ConstructorStanding: Identifiable, Codable, Hashable {
    let position: String
    let points: String
    let wins: String
    let Constructor: Constructor
    var id: String { Constructor.constructorId }
}

struct CalendarResponse: Decodable {
    struct Data: Decodable {
        struct Table: Decodable {
            let season: String
            let Races: [Race]
        }
        let RaceTable: Table
    }
    let MRData: Data
}

struct DriverStandingsResponse: Decodable {
    struct Data: Decodable {
        struct Table: Decodable {
            let season: String
            let StandingsLists: [List]
        }
        struct List: Decodable { let DriverStandings: [DriverStanding] }
        let StandingsTable: Table
    }
    let MRData: Data
}

struct ConstructorStandingsResponse: Decodable {
    struct Data: Decodable {
        struct Table: Decodable {
            let season: String
            let StandingsLists: [List]
        }
        struct List: Decodable { let ConstructorStandings: [ConstructorStanding] }
        let StandingsTable: Table
    }
    let MRData: Data
}

extension Date {
    static func fromRace(date: String, time: String?) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd'T'HH:mm:ss'Z'"
        return formatter.date(from: "\(date)T\(time ?? "00:00:00Z")")
    }
}
