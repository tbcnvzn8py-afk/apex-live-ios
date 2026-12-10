import XCTest
@testable import ApexLive

final class ReliabilityTests: XCTestCase {
    private func session() -> OpenF1Session {
        OpenF1Session(
            sessionKey: 1, sessionType: "Race", sessionName: "Race",
            dateStart: Date(timeIntervalSince1970: 1_000), dateEnd: Date(timeIntervalSince1970: 2_000),
            meetingKey: 9, circuitKey: 70, circuitShortName: "Yas Marina Circuit",
            countryCode: "UAE", countryName: "United Arab Emirates", location: "Yas Marina",
            year: 2026, isCancelled: false
        )
    }

    private func race(_ season: String, id: String = "yas_marina", name: String = "Abu Dhabi Grand Prix") -> Race {
        Race(
            season: season, round: "1", raceName: name,
            Circuit: Circuit(circuitId: id, circuitName: "Yas Marina Circuit", Location: CircuitLocation(locality: "Abu Dhabi", country: "UAE")),
            date: "2026-01-01", time: "12:00:00Z", FirstPractice: nil, SecondPractice: nil,
            ThirdPractice: nil, Qualifying: nil, Sprint: nil, SprintQualifying: nil
        )
    }

    func testResultMatchingUsesCircuitIDAndSeason() {
        let weekend = RaceWeekend(meeting: nil, sessions: [session()])
        let matched = RaceMatching.race(for: weekend, in: [race("2025"), race("2026")])
        XCTAssertEqual(matched?.season, "2026")
        XCTAssertEqual(matched?.Circuit.circuitId, "yas_marina")
        XCTAssertEqual(RaceMatching.circuitID(for: "Madring"), "madring")
        XCTAssertEqual(RaceMatching.circuitID(for: "Autódromo José Carlos Pace"), "interlagos")
    }

    func testSprintFlagAndRaceControlSessionDecoding() throws {
        XCTAssertFalse(race("2026").hasSprint)
        let sprintRace = Race(
            season: "2026", round: "1", raceName: "Abu Dhabi Grand Prix",
            Circuit: Circuit(circuitId: "yas_marina", circuitName: "Yas Marina Circuit", Location: CircuitLocation(locality: "Abu Dhabi", country: "UAE")),
            date: "2026-01-01", time: "12:00:00Z", FirstPractice: nil, SecondPractice: nil,
            ThirdPractice: nil, Qualifying: nil, Sprint: EventTime(date: "2026-01-01", time: "08:00:00Z"), SprintQualifying: nil
        )
        XCTAssertTrue(sprintRace.hasSprint)

        let json = """
        [{"session_key":11436,"date":"2026-12-06T14:38:27+00:00","driver_number":63,"lap_number":58,"category":"Flag","flag":"BLACK AND WHITE","scope":"Driver","message":"BLACK AND WHITE FLAG FOR CAR 63 (RUS) - TRACK LIMITS"}]
        """.data(using: .utf8)!
        let messages = try APIClient.decoder.decode([RaceControlMessage].self, from: json)
        XCTAssertEqual(messages.first?.sessionKey, 11436)
        XCTAssertEqual(messages.first?.chineseSummary, "黑白旗警告")
    }

    func testMissingPositionTextFallsBackToPosition() throws {
        let json = """
        {"MRData":{"RaceTable":{"Races":[{"Results":[{"number":"3","position":"7","positionText":null,"points":"6","Driver":{"driverId":"max_verstappen","code":"VER","givenName":"Max","familyName":"Verstappen","dateOfBirth":"1997-09-30","nationality":"Dutch"},"Constructor":{"constructorId":"red_bull","name":"Red Bull","nationality":"Austrian"},"grid":"4","laps":"58","status":"Finished"}]}]}}}
        """.data(using: .utf8)!
        let response = try APIClient.decoder.decode(RaceResultsResponse.self, from: json)
        XCTAssertEqual(response.MRData.RaceTable.Races.first?.Results.first?.displayPosition, "7")
    }
}
