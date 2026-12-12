import XCTest
@testable import ApexLive

final class TeamRadioAndSectorTests: XCTestCase {
    func testPublicTeamRadioDecoding() throws {
        let json = """
        [{"meeting_key":1302,"session_key":11436,"driver_number":3,"date":"2026-12-06T12:55:14.444000+00:00","recording_url":"https://livetiming.formula1.com/static/2026/Race/VER_3.mp3"}]
        """.data(using: .utf8)!
        let messages = try APIClient.decoder.decode([TeamRadioMessage].self, from: json)
        XCTAssertEqual(messages.count, 1)
        XCTAssertEqual(messages.first?.driverNumber, 3)
        XCTAssertEqual(messages.first?.sessionKey, 11436)
        XCTAssertEqual(messages.first?.url?.absoluteString, "https://livetiming.formula1.com/static/2026/Race/VER_3.mp3")
    }

    func testThreeSectorTimesDecodeAndMatchCompletedLap() throws {
        let json = """
        [{"driver_number":3,"lap_number":20,"date_start":"2026-12-06T13:25:00.000000+00:00","lap_duration":89.407,"duration_sector_1":18.309,"duration_sector_2":37.391,"duration_sector_3":33.707,"i1_speed":286,"i2_speed":292,"st_speed":305,"is_pit_out_lap":false}]
        """.data(using: .utf8)!
        let laps = try APIClient.decoder.decode([LapUpdate].self, from: json)
        let lap = try XCTUnwrap(laps.first)
        XCTAssertEqual(lap.durationSector1, 18.309)
        XCTAssertEqual(lap.durationSector2, 37.391)
        XCTAssertEqual(lap.durationSector3, 33.707)
        let sectors = [lap.durationSector1, lap.durationSector2, lap.durationSector3].compactMap { $0 }.reduce(0, +)
        XCTAssertEqual(sectors, lap.lapDuration ?? 0, accuracy: 0.001)
        XCTAssertEqual(TimingFormat.sector(lap.durationSector1), "18.309")
        XCTAssertEqual(TimingFormat.lap(lap.lapDuration), "1:29.407")
    }

    func testChineseTranslationResponseParsing() throws {
        let data = """
        {"responseStatus":200,"responseData":{"translatedText":"进站进站。我们正在检查前翼。"}}
        """.data(using: .utf8)!
        XCTAssertEqual(try TeamRadioTranslator.parse(data), "进站进站。我们正在检查前翼。")
    }

    func testTranslationRejectsQuotaWarning() {
        let data = """
        {"responseStatus":429,"responseData":{"translatedText":"MYMEMORY WARNING: YOU USED ALL AVAILABLE FREE TRANSLATIONS"}}
        """.data(using: .utf8)!
        XCTAssertThrowsError(try TeamRadioTranslator.parse(data))
    }
}
