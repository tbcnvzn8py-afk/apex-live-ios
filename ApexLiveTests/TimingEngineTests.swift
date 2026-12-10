import XCTest
@testable import ApexLive

final class TimingEngineTests: XCTestCase {
    private func driver(_ number: Int, _ acronym: String) -> OpenF1Driver {
        OpenF1Driver(
            sessionKey: 1, driverNumber: number, broadcastName: acronym,
            fullName: "Driver \(acronym)", nameAcronym: acronym,
            teamName: "McLaren", teamColour: "F47600",
            firstName: "Driver", lastName: acronym, headshotURL: nil
        )
    }

    func testLatestPositionWinsAndRowsAreSorted() {
        let now = Date()
        let positions = [
            PositionUpdate(date: now.addingTimeInterval(-10), driverNumber: 4, position: 2),
            PositionUpdate(date: now, driverNumber: 4, position: 1),
            PositionUpdate(date: now, driverNumber: 1, position: 2)
        ]
        let rows = TimingEngine.build(
            drivers: [driver(1, "VER"), driver(4, "NOR")], positions: positions,
            intervals: [], laps: [], stints: []
        )
        XCTAssertEqual(rows.map { $0.position }, [1, 2])
        XCTAssertEqual(rows.first?.driver.driverNumber, 4)
    }

    func testLatestLapAndPitCountAreUsed() {
        let old = LapUpdate(driverNumber: 4, lapNumber: 9, dateStart: Date(timeIntervalSince1970: 100), lapDuration: 90, durationSector1: 20, durationSector2: 40, durationSector3: 30, i1Speed: 280, i2Speed: 290, stSpeed: 300, isPitOutLap: false)
        let new = LapUpdate(driverNumber: 4, lapNumber: 10, dateStart: Date(timeIntervalSince1970: 200), lapDuration: 89.075, durationSector1: 18.06, durationSector2: 37.422, durationSector3: 33.593, i1Speed: 288, i2Speed: 316, stSpeed: 307, isPitOutLap: false)
        let stints = [
            Stint(driverNumber: 4, stintNumber: 1, lapStart: 1, lapEnd: 5, compound: "MEDIUM", tyreAgeAtStart: 0),
            Stint(driverNumber: 4, stintNumber: 2, lapStart: 6, lapEnd: 10, compound: "HARD", tyreAgeAtStart: 0)
        ]
        let row = TimingEngine.build(drivers: [driver(4, "NOR")], positions: [], intervals: [], laps: [old, new], stints: stints).first
        XCTAssertEqual(row?.lap?.lapNumber, 10)
        XCTAssertEqual(row?.stint?.compound, "HARD")
        XCTAssertEqual(row?.pitCount, 1)
        XCTAssertEqual(TimingFormat.tyreAge(entry: row!), 5)
    }

    func testTimingFormatting() {
        XCTAssertEqual(TimingFormat.lap(89.075), "1:29.075")
        XCTAssertEqual(TimingFormat.lap(nil), "—")
        XCTAssertEqual(TimingFormat.gap(NumberOrString(number: 0.429), position: 2), "+0.429")
        XCTAssertEqual(TimingFormat.gap(NumberOrString(text: "1 LAP"), position: 9), "1 圈")
        XCTAssertEqual(TimingFormat.compound("INTERMEDIATE"), "半雨胎")
    }

    func testOpenF1DecoderHandlesFractionalDatesAndHeadshot() throws {
        let json = """
        [{"session_key":1,"driver_number":4,"broadcast_name":"L NORRIS","full_name":"Lando NORRIS","name_acronym":"NOR","team_name":"McLaren","team_colour":"F47600","first_name":"Lando","last_name":"NORRIS","headshot_url":"https://example.com/driver.png"}]
        """.data(using: .utf8)!
        let drivers = try APIClient.decoder.decode([OpenF1Driver].self, from: json)
        XCTAssertEqual(drivers.first?.headshotURL, "https://example.com/driver.png")

        let intervalJSON = """
        [{"date":"2026-12-06T14:32:34.638000+00:00","driver_number":4,"gap_to_leader":"1 LAP","interval":0.944}]
        """.data(using: .utf8)!
        let intervals = try APIClient.decoder.decode([IntervalUpdate].self, from: intervalJSON)
        XCTAssertEqual(intervals.first?.gapToLeader?.text, "1 LAP")
        XCTAssertEqual(intervals.first?.interval?.number, 0.944)
    }

    func testRaceDateAndCalendarDecoding() throws {
        let date = Date.fromRace(date: "2026-03-08", time: "04:00:00Z")
        XCTAssertEqual(date?.timeIntervalSince1970, 1_772_942_400)
        let json = """
        {"MRData":{"RaceTable":{"season":"2026","Races":[{"season":"2026","round":"1","raceName":"Australian Grand Prix","Circuit":{"circuitId":"albert_park","circuitName":"Albert Park Grand Prix Circuit","Location":{"locality":"Melbourne","country":"Australia"}},"date":"2026-03-08","time":"04:00:00Z"}]}}}
        """.data(using: .utf8)!
        let response = try APIClient.decoder.decode(CalendarResponse.self, from: json)
        XCTAssertEqual(response.MRData.RaceTable.Races.first?.chineseName, "澳大利亚大奖赛")
    }

    func testSessionStatusUsesRealClock() {
        let start = Date(timeIntervalSince1970: 1_000)
        let session = OpenF1Session(sessionKey: 1, sessionType: "Race", sessionName: "Race", dateStart: start, dateEnd: start.addingTimeInterval(3600), meetingKey: 1, circuitKey: 1, circuitShortName: "Yas Marina", countryCode: "UAE", countryName: "United Arab Emirates", location: "Yas Marina", year: 2026, isCancelled: false)
        XCTAssertEqual(session.status(at: start.addingTimeInterval(-1)), "即将开始")
        XCTAssertEqual(session.status(at: start), "LIVE 直播中")
        XCTAssertEqual(session.status(at: start.addingTimeInterval(3601)), "已结束")
    }
}
