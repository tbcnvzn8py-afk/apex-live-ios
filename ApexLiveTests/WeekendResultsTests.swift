import XCTest
@testable import ApexLive

final class WeekendResultsTests: XCTestCase {
    private func meeting() -> OpenF1Meeting {
        OpenF1Meeting(
            meetingKey: 1302, meetingName: "Abu Dhabi Grand Prix", meetingOfficialName: nil,
            countryCode: "UAE", countryName: "United Arab Emirates", countryFlag: nil,
            circuitKey: 70, circuitShortName: "Yas Marina Circuit", circuitType: "Permanent",
            circuitInfoURL: nil, circuitImage: nil
        )
    }

    private func session(_ key: Int, _ name: String, _ start: String, _ end: String) throws -> OpenF1Session {
        OpenF1Session(
            sessionKey: key, sessionType: name, sessionName: name,
            dateStart: Date.fromRace(date: start, time: "09:00:00Z")!,
            dateEnd: Date.fromRace(date: end, time: "11:00:00Z")!,
            meetingKey: 1302, circuitKey: 70, circuitShortName: "Yas Marina Circuit",
            countryCode: "UAE", countryName: "United Arab Emirates",
            location: "Yas Marina", year: 2026, isCancelled: false
        )
    }

    func testWeekendCombinesThreeDaysAndUsesRaceResultSession() throws {
        let weekend = RaceWeekend(meeting: meeting(), sessions: [
            try session(3, "Race", "2026-12-06", "2026-12-06"),
            try session(1, "Practice 1", "2026-12-04", "2026-12-04"),
            try session(2, "Qualifying", "2026-12-05", "2026-12-05")
        ])
        XCTAssertEqual(weekend.title, "阿布扎比大奖赛")
        XCTAssertEqual(weekend.dateRangeText, "12月4日 – 6日")
        XCTAssertEqual(weekend.sessions.map(\.sessionName), ["Practice 1", "Qualifying", "Race"])
        XCTAssertEqual(weekend.representativeSession?.sessionName, "Race")
        XCTAssertTrue(weekend.isFinished)
    }

    func testRaceAndQualifyingResultDecoding() throws {
        let raceJSON = """
        {"MRData":{"RaceTable":{"Races":[{"Results":[{"number":"3","position":"2","positionText":"2","points":"18","Driver":{"driverId":"max_verstappen","permanentNumber":"3","code":"VER","givenName":"Max","familyName":"Verstappen","dateOfBirth":"1997-09-30","nationality":"Dutch"},"Constructor":{"constructorId":"red_bull","name":"Red Bull","nationality":"Austrian"},"grid":"4","laps":"58","status":"Finished","Time":{"millis":"5258307","time":"+1.672"},"FastestLap":{"rank":"1","lap":"36","Time":{"time":"1:27.335"}}}]}]}}}
        """.data(using: .utf8)!
        let race = try APIClient.decoder.decode(RaceResultsResponse.self, from: raceJSON)
        let result = race.MRData.RaceTable.Races.first?.Results.first
        XCTAssertEqual(result?.resultText, "+1.672")
        XCTAssertEqual(result?.FastestLap?.Time?.time, "1:27.335")
        XCTAssertEqual(result?.Driver.chineseName, "马克斯·维斯塔潘")

        let qualifyingJSON = """
        {"MRData":{"RaceTable":{"Races":[{"QualifyingResults":[{"number":"6","position":"1","Driver":{"driverId":"hadjar","permanentNumber":"6","code":"HAD","givenName":"Isack","familyName":"Hadjar","dateOfBirth":"2004-09-28","nationality":"French"},"Constructor":{"constructorId":"red_bull","name":"Red Bull","nationality":"Austrian"},"Q1":"1:24.544","Q2":"1:24.110","Q3":"1:23.956"}]}]}}}
        """.data(using: .utf8)!
        let qualifying = try APIClient.decoder.decode(QualifyingResultsResponse.self, from: qualifyingJSON)
        XCTAssertEqual(qualifying.MRData.RaceTable.Races.first?.QualifyingResults.first?.Q3, "1:23.956")
        XCTAssertEqual(F1Localization.resultStatus("Engine"), "引擎故障")
        XCTAssertEqual(F1Localization.resultStatus("+1 Lap"), "+1 圈")
    }

    func testFixedDateAndRaceState() throws {
        let race = Race(
            season: "2026", round: "23", raceName: "Abu Dhabi Grand Prix",
            Circuit: Circuit(circuitId: "yas_marina", circuitName: "Yas Marina Circuit", Location: CircuitLocation(locality: "Abu Dhabi", country: "UAE")),
            date: "2026-12-06", time: "13:00:00Z",
            FirstPractice: nil, SecondPractice: nil, ThirdPractice: nil,
            Qualifying: nil, Sprint: nil, SprintQualifying: nil
        )
        XCTAssertEqual(TimingFormat.dayNumber(race.startDate), "06")
        XCTAssertFalse(TimingFormat.weekdayShort(race.startDate).contains("\n"))
        let during = race.startDate!.addingTimeInterval(3600)
        XCTAssertTrue(race.isOngoing(at: during))
        XCTAssertFalse(race.isFinished(at: during))
        XCTAssertTrue(race.isFinished(at: race.startDate!.addingTimeInterval(4 * 3600)))
    }

    func testPreSeasonTestingWeekendIsIncludedWithAllDays() throws {
        let testingMeeting = OpenF1Meeting(
            meetingKey: 1309, meetingName: "Pre-Season Testing", meetingOfficialName: nil,
            countryCode: "BRN", countryName: "Bahrain", countryFlag: nil,
            circuitKey: 63, circuitShortName: "Sakhir", circuitType: "Permanent",
            circuitInfoURL: nil, circuitImage: nil
        )
        let days = ["Day 1", "Day 2", "Day 3"].enumerated().map { index, name in
            OpenF1Session(
                sessionKey: 100 + index, sessionType: "Practice", sessionName: name,
                dateStart: Date.fromRace(date: "2027-02-2\(4 + index)", time: "04:00:00Z")!,
                dateEnd: Date.fromRace(date: "2027-02-2\(4 + index)", time: "12:00:00Z")!,
                meetingKey: 1309, circuitKey: 63, circuitShortName: "Sakhir",
                countryCode: "BRN", countryName: "Bahrain", location: "Sakhir", year: 2027, isCancelled: false
            )
        }
        let weekend = RaceWeekend(meeting: testingMeeting, sessions: days)
        XCTAssertTrue(weekend.isTesting)
        XCTAssertEqual(weekend.year, 2027)
        XCTAssertEqual(weekend.title, "巴林国际赛车场季前测试")
        XCTAssertEqual(weekend.sessions.count, 3)
        XCTAssertEqual(weekend.representativeSession?.sessionName, "Day 1")
        XCTAssertEqual(weekend.sessions.first?.localizedName, "第 1 天")
    }
}
