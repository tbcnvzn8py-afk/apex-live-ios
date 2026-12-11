import Foundation

enum UITestMode {
    static let enabled: Bool = {
        #if DEBUG
        return ProcessInfo.processInfo.arguments.contains("--ui-testing")
        #else
        return false
        #endif
    }()
}

#if DEBUG
enum UITestData {
    static func date(_ value: String) -> Date {
        ISO8601DateFormatter().date(from: value)!
    }

    static func driver(_ code: String, _ name: String, _ team: String, _ color: String) -> OpenF1Driver {
        OpenF1Driver(
            sessionKey: 11436, driverNumber: ["VER": 3, "PIA": 81, "ANT": 12, "RUS": 63, "HAD": 6, "NOR": 1][code] ?? 0,
            broadcastName: code, fullName: name, nameAcronym: code,
            teamName: team, teamColour: color, firstName: nil, lastName: nil, headshotURL: nil
        )
    }

    static func seasonDriver(_ code: String, _ given: String, _ family: String, _ nationality: String) -> SeasonDriver {
        SeasonDriver(
            driverId: family.lowercased(), permanentNumber: nil, code: code,
            givenName: given, familyName: family, nationality: nationality
        )
    }

    static let meeting = OpenF1Meeting(
        meetingKey: 1302, meetingName: "Abu Dhabi Grand Prix", meetingOfficialName: nil,
        countryCode: "UAE", countryName: "United Arab Emirates", countryFlag: nil,
        circuitKey: 70, circuitShortName: "Yas Marina Circuit", circuitType: "Permanent",
        circuitInfoURL: nil, circuitImage: nil
    )

    static let sessions = [
        OpenF1Session(sessionKey: 11429, sessionType: "Practice", sessionName: "Practice 1",
            dateStart: date("2026-12-04T09:30:00Z"), dateEnd: date("2026-12-04T10:30:00Z"),
            meetingKey: 1302, circuitKey: 70, circuitShortName: "Yas Marina Circuit",
            countryCode: "UAE", countryName: "United Arab Emirates", location: "Yas Marina", year: 2026, isCancelled: false),
        OpenF1Session(sessionKey: 11432, sessionType: "Qualifying", sessionName: "Qualifying",
            dateStart: date("2026-12-05T13:00:00Z"), dateEnd: date("2026-12-05T14:00:00Z"),
            meetingKey: 1302, circuitKey: 70, circuitShortName: "Yas Marina Circuit",
            countryCode: "UAE", countryName: "United Arab Emirates", location: "Yas Marina", year: 2026, isCancelled: false),
        OpenF1Session(sessionKey: 11436, sessionType: "Race", sessionName: "Race",
            dateStart: date("2026-12-06T13:00:00Z"), dateEnd: date("2026-12-06T15:00:00Z"),
            meetingKey: 1302, circuitKey: 70, circuitShortName: "Yas Marina Circuit",
            countryCode: "UAE", countryName: "United Arab Emirates", location: "Yas Marina", year: 2026, isCancelled: false)
    ]

    static let liveRows: [LeaderboardEntry] = [
        LeaderboardEntry(position: 1, positionChange: 3, driver: driver("VER", "Max Verstappen", "Red Bull Racing", "4781D7"), gapToLeader: nil, interval: nil, lap: nil, stint: nil, pitCount: 1),
        LeaderboardEntry(position: 2, positionChange: 3, driver: driver("PIA", "Oscar Piastri", "McLaren", "F47600"), gapToLeader: NumberOrString(number: 1.672), interval: NumberOrString(number: 0.429), lap: nil, stint: nil, pitCount: 1),
        LeaderboardEntry(position: 3, positionChange: -1, driver: driver("ANT", "Kimi Antonelli", "Mercedes", "00D7B6"), gapToLeader: NumberOrString(number: 5.221), interval: NumberOrString(number: 3.549), lap: nil, stint: nil, pitCount: 0),
        LeaderboardEntry(position: 4, positionChange: 0, driver: driver("RUS", "George Russell", "Mercedes", "00D7B6"), gapToLeader: NumberOrString(number: 8.002), interval: NumberOrString(number: 2.781), lap: nil, stint: nil, pitCount: 0),
        LeaderboardEntry(position: 5, positionChange: -4, driver: driver("HAD", "Isack Hadjar", "Red Bull Racing", "4781D7"), gapToLeader: NumberOrString(text: "1 LAP"), interval: NumberOrString(text: "1 LAP"), lap: nil, stint: nil, pitCount: 2),
        LeaderboardEntry(position: 6, positionChange: 0, driver: driver("NOR", "Lando Norris", "McLaren", "F47600"), gapToLeader: nil, interval: nil, lap: nil, stint: nil, pitCount: 0)
    ]

    static let messages = [
        RaceControlMessage(sessionKey: 11436, date: date("2026-12-06T14:30:00Z"), driverNumber: 63, lapNumber: 42, category: "Penalty", flag: nil, scope: "Driver", message: "5 SECOND TIME PENALTY FOR CAR 63 (RUS) - CAUSING A COLLISION"),
        RaceControlMessage(sessionKey: 11436, date: date("2026-12-06T14:25:00Z"), driverNumber: nil, lapNumber: 40, category: "Flag", flag: "YELLOW", scope: "Track", message: "DOUBLE YELLOW FLAG IN SECTOR 2"),
        RaceControlMessage(sessionKey: 11429, date: date("2026-12-04T09:40:00Z"), driverNumber: 87, lapNumber: 3, category: "Flag", flag: "BLACK AND WHITE", scope: "Driver", message: "CAR 87 (BEA) TIME 1:30.992 DELETED - TRACK LIMITS AT TURN 1 LAP 3 13:33:30")
    ]

    static let weather = WeatherSample(date: date("2026-12-06T14:30:00Z"), airTemperature: 25.4, trackTemperature: 28.8, humidity: 71.2, rainfall: 0, windSpeed: 1.3)

    static let races = [
        Race(season: "2026", round: "23", raceName: "Abu Dhabi Grand Prix",
            Circuit: Circuit(circuitId: "yas_marina", circuitName: "Yas Marina Circuit", Location: CircuitLocation(locality: "Abu Dhabi", country: "UAE")),
            date: "2026-12-06", time: "13:00:00Z", FirstPractice: nil, SecondPractice: nil,
            ThirdPractice: nil, Qualifying: nil, Sprint: nil, SprintQualifying: nil),
        Race(season: "2026", round: "24", raceName: "Test Future Grand Prix",
            Circuit: Circuit(circuitId: "monza", circuitName: "Autodromo Nazionale di Monza", Location: CircuitLocation(locality: "Monza", country: "Italy")),
            date: "2026-12-20", time: "13:00:00Z", FirstPractice: nil, SecondPractice: nil,
            ThirdPractice: nil, Qualifying: nil, Sprint: nil, SprintQualifying: nil),
        Race(season: "2027", round: "1", raceName: "Australian Grand Prix",
            Circuit: Circuit(circuitId: "albert_park", circuitName: "Albert Park Grand Prix Circuit", Location: CircuitLocation(locality: "Melbourne", country: "Australia")),
            date: "2027-01-10", time: "04:00:00Z", FirstPractice: nil, SecondPractice: nil,
            ThirdPractice: nil, Qualifying: nil, Sprint: nil, SprintQualifying: nil)
    ]

    static let driverStandings = [
        DriverStanding(position: "1", points: "442", wins: "10", Driver: seasonDriver("ANT", "Andrea Kimi", "Antonelli", "Italian"), Constructors: [Constructor(constructorId: "mercedes", name: "Mercedes", nationality: "German")]),
        DriverStanding(position: "2", points: "341", wins: "5", Driver: seasonDriver("VER", "Max", "Verstappen", "Dutch"), Constructors: [Constructor(constructorId: "red_bull", name: "Red Bull", nationality: "Austrian")]),
        DriverStanding(position: "3", points: "294", wins: "3", Driver: seasonDriver("RUS", "George", "Russell", "British"), Constructors: [Constructor(constructorId: "mercedes", name: "Mercedes", nationality: "German")])
    ]

    static let constructorStandings = [
        ConstructorStanding(position: "1", points: "736", wins: "13", Constructor: Constructor(constructorId: "mercedes", name: "Mercedes", nationality: "German")),
        ConstructorStanding(position: "2", points: "545", wins: "2", Constructor: Constructor(constructorId: "ferrari", name: "Ferrari", nationality: "Italian")),
        ConstructorStanding(position: "3", points: "485", wins: "5", Constructor: Constructor(constructorId: "red_bull", name: "Red Bull", nationality: "Austrian"))
    ]

    static let raceResults = [
        RaceResult(number: "3", position: "1", positionText: "1", points: "25", Driver: seasonDriver("VER", "Max", "Verstappen", "Dutch"), Constructor: Constructor(constructorId: "red_bull", name: "Red Bull", nationality: "Austrian"), grid: "4", laps: "58", status: "Finished", Time: ResultTime(millis: "5256635", time: "1:27:36.635"), FastestLap: FastestLap(rank: "1", lap: "36", Time: ResultTime(millis: nil, time: "1:27.335"))),
        RaceResult(number: "81", position: "2", positionText: "2", points: "18", Driver: seasonDriver("PIA", "Oscar", "Piastri", "Australian"), Constructor: Constructor(constructorId: "mclaren", name: "McLaren", nationality: "British"), grid: "5", laps: "58", status: "Finished", Time: ResultTime(millis: "5258307", time: "+1.672"), FastestLap: nil),
        RaceResult(number: "12", position: "3", positionText: "3", points: "15", Driver: seasonDriver("ANT", "Andrea Kimi", "Antonelli", "Italian"), Constructor: Constructor(constructorId: "mercedes", name: "Mercedes", nationality: "German"), grid: "2", laps: "58", status: "Finished", Time: ResultTime(millis: nil, time: "+5.221"), FastestLap: nil)
    ]

    static let qualifyingResults = [
        QualifyingResult(number: "6", position: "1", Driver: seasonDriver("HAD", "Isack", "Hadjar", "French"), Constructor: Constructor(constructorId: "red_bull", name: "Red Bull", nationality: "Austrian"), Q1: "1:24.544", Q2: "1:24.110", Q3: "1:23.956"),
        QualifyingResult(number: "12", position: "2", Driver: seasonDriver("ANT", "Andrea Kimi", "Antonelli", "Italian"), Constructor: Constructor(constructorId: "mercedes", name: "Mercedes", nationality: "German"), Q1: "1:25.142", Q2: "1:24.692", Q3: "1:24.073"),
        QualifyingResult(number: "63", position: "3", Driver: seasonDriver("RUS", "George", "Russell", "British"), Constructor: Constructor(constructorId: "mercedes", name: "Mercedes", nationality: "German"), Q1: "1:24.965", Q2: "1:24.495", Q3: nil)
    ]
}
#endif
