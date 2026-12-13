import Foundation

struct OpenF1Session: Identifiable, Codable, Hashable {
    let sessionKey: Int
    let sessionType: String
    let sessionName: String
    let dateStart: Date
    let dateEnd: Date
    let meetingKey: Int
    let circuitKey: Int
    let circuitShortName: String
    let countryCode: String
    let countryName: String
    let location: String
    let year: Int
    let isCancelled: Bool?

    var id: Int { sessionKey }
    var localizedName: String {
        let names = [
            "Practice 1": "第一次练习赛", "Practice 2": "第二次练习赛",
            "Practice 3": "第三次练习赛", "Qualifying": "排位赛",
            "Sprint Qualifying": "冲刺排位赛", "Sprint Shootout": "冲刺排位赛",
            "Sprint": "冲刺赛", "Race": "正赛",
            "Day 1": "第 1 天", "Day 2": "第 2 天", "Day 3": "第 3 天"
        ]
        return names[sessionName] ?? sessionName
    }
    var countryChinese: String {
        let names = ["Australia": "澳大利亚", "China": "中国", "Japan": "日本",
            "Bahrain": "巴林", "Saudi Arabia": "沙特阿拉伯", "United States": "美国",
            "USA": "美国", "Italy": "意大利", "Monaco": "摩纳哥", "Canada": "加拿大",
            "Spain": "西班牙", "Austria": "奥地利", "United Kingdom": "英国",
            "Belgium": "比利时", "Hungary": "匈牙利", "Netherlands": "荷兰",
            "Azerbaijan": "阿塞拜疆", "Singapore": "新加坡", "Mexico": "墨西哥",
            "Brazil": "巴西", "Qatar": "卡塔尔", "United Arab Emirates": "阿联酋"]
        return names[countryName] ?? countryName
    }
    var circuitChineseName: String { F1Localization.circuit(circuitShortName) }
    func isLive(at date: Date = Date()) -> Bool {
        date >= dateStart && date <= dateEnd
    }
    func status(at date: Date = Date()) -> String {
        if date < dateStart { return "即将开始" }
        return isLive(at: date) ? "LIVE 直播中" : "已结束"
    }
}

struct OpenF1Meeting: Identifiable, Codable, Hashable {
    let meetingKey: Int
    let meetingName: String
    let meetingOfficialName: String?
    let countryCode: String?
    let countryName: String?
    let countryFlag: String?
    let circuitKey: Int
    let circuitShortName: String
    let circuitType: String?
    let circuitInfoURL: String?
    let circuitImage: String?

    var id: Int { meetingKey }
    enum CodingKeys: String, CodingKey {
        case meetingKey, meetingName, meetingOfficialName, countryCode, countryName
        case countryFlag, circuitKey, circuitShortName, circuitType, circuitImage
        case circuitInfoURL = "circuitInfoUrl"
    }
}

struct OpenF1Driver: Identifiable, Codable, Hashable {
    let sessionKey: Int
    let driverNumber: Int
    let broadcastName: String
    let fullName: String
    let nameAcronym: String
    let teamName: String
    let teamColour: String
    let firstName: String?
    let lastName: String?
    let headshotURL: String?

    enum CodingKeys: String, CodingKey {
        case sessionKey, driverNumber, broadcastName, fullName, nameAcronym
        case teamName, teamColour, firstName, lastName
        case headshotURL = "headshotUrl"
    }

    var id: Int { driverNumber }
    var displayName: String {
        guard let firstName, let lastName else { return fullName }
        return "\(firstName) \(lastName.capitalized)"
    }
    var chineseName: String { F1Localization.driver(nameAcronym) ?? displayName }
    var teamChineseName: String { F1Localization.team(teamName) }
}

struct PositionUpdate: Codable, Hashable {
    let date: Date
    let driverNumber: Int
    let position: Int
}

struct NumberOrString: Codable, Hashable {
    let number: Double?
    let text: String?

    init(number: Double) { self.number = number; self.text = nil }
    init(text: String) { self.number = nil; self.text = text }

    init(from decoder: Decoder) throws {
        let box = try decoder.singleValueContainer()
        if let value = try? box.decode(Double.self) {
            number = value; text = nil
        } else if let value = try? box.decode(String.self) {
            number = Double(value); text = value
        } else {
            number = nil; text = nil
        }
    }

    func encode(to encoder: Encoder) throws {
        var box = encoder.singleValueContainer()
        if let number { try box.encode(number) } else { try box.encode(text) }
    }
}

struct IntervalUpdate: Codable, Hashable {
    let date: Date
    let driverNumber: Int
    let gapToLeader: NumberOrString?
    let interval: NumberOrString?
}

struct LapUpdate: Codable, Hashable {
    let driverNumber: Int
    let lapNumber: Int
    let dateStart: Date?
    let lapDuration: Double?
    let durationSector1: Double?
    let durationSector2: Double?
    let durationSector3: Double?
    let i1Speed: Int?
    let i2Speed: Int?
    let stSpeed: Int?
    let isPitOutLap: Bool?
}

struct LocationUpdate: Codable, Hashable {
    let date: Date
    let driverNumber: Int
    let x: Double
    let y: Double
    let z: Double?
}

struct Stint: Codable, Hashable {
    let driverNumber: Int
    let stintNumber: Int
    let lapStart: Int
    let lapEnd: Int
    let compound: String?
    let tyreAgeAtStart: Int?
}

struct RaceControlMessage: Identifiable, Codable, Hashable {
    let sessionKey: Int?
    let date: Date
    let driverNumber: Int?
    let lapNumber: Int?
    let category: String
    let flag: String?
    let scope: String?
    let message: String
    var id: String { "\(sessionKey ?? 0)-\(date.timeIntervalSince1970)-\(driverNumber ?? 0)-\(message)" }
    var chineseSummary: String { F1Localization.raceControlSummary(message) }
    var chineseMessage: String { F1Localization.raceControlTranslation(message) }
}

struct TeamRadioMessage: Identifiable, Codable, Hashable {
    let meetingKey: Int?
    let sessionKey: Int
    let date: Date
    let driverNumber: Int
    let recordingURL: String

    var id: String { "\(sessionKey)-\(driverNumber)-\(date.timeIntervalSince1970)" }
    var url: URL? { URL(string: recordingURL) }

    enum CodingKeys: String, CodingKey {
        case meetingKey, sessionKey, date, driverNumber
        case recordingURL = "recordingUrl"
    }
}

struct WeatherSample: Codable, Hashable {
    let date: Date
    let airTemperature: Double
    let trackTemperature: Double
    let humidity: Double
    let rainfall: Int
    let windSpeed: Double
}

struct LeaderboardEntry: Identifiable, Codable, Hashable {
    let position: Int
    let positionChange: Int?
    let driver: OpenF1Driver
    let gapToLeader: NumberOrString?
    let interval: NumberOrString?
    let lap: LapUpdate?
    let stint: Stint?
    let pitCount: Int

    var id: Int { driver.driverNumber }
    var teamColor: String { driver.teamColour }
}
