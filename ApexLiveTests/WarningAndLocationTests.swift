import XCTest
@testable import ApexLive

final class WarningAndLocationTests: XCTestCase {
    private func message(_ number: Int, _ text: String, seconds: Double) -> RaceControlMessage {
        RaceControlMessage(
            sessionKey: 1, date: Date(timeIntervalSince1970: seconds), driverNumber: number,
            lapNumber: nil, category: "Flag", flag: nil, scope: "Driver", message: text
        )
    }

    func testDriverWarningSummaryClassifiesAndDeduplicatesMessages() {
        let messages = [
            message(87, "CAR 87 (BEA) TIME 1:30.992 DELETED - TRACK LIMITS AT TURN 1", seconds: 1),
            message(87, "BLACK AND WHITE FLAG FOR CAR 87 (BEA) - UNSAFE DRIVING", seconds: 2),
            message(63, "CAR 63 (RUS) UNDER INVESTIGATION FOR CAUSING A COLLISION", seconds: 3),
            message(63, "5 SECOND TIME PENALTY FOR CAR 63 (RUS)", seconds: 4),
            message(63, "NO FURTHER ACTION FOR CAR 63 (RUS)", seconds: 5)
        ]
        let summaries = RaceControlAnalyzer.summaries(messages)
        XCTAssertEqual(summaries[87]?.trackLimits, 1)
        XCTAssertEqual(summaries[87]?.flags, 1)
        XCTAssertEqual(summaries[87]?.total, 2)
        XCTAssertEqual(summaries[87]?.primaryText, "赛道限制 1")
        XCTAssertEqual(summaries[63]?.investigations, 1)
        XCTAssertEqual(summaries[63]?.penalties, 1)
        XCTAssertEqual(summaries[63]?.total, 2)
    }

    func testMultiCarIncidentAssignsEveryMentionedDriver() {
        let incident = RaceControlMessage(
            sessionKey: 1, date: Date(timeIntervalSince1970: 10), driverNumber: nil,
            lapNumber: nil, category: "Investigation", flag: nil, scope: "Track",
            message: "INCIDENT INVOLVING CARS 63 (RUS) AND 4 (NOR) UNDER INVESTIGATION"
        )
        let summaries = RaceControlAnalyzer.summaries([incident])
        XCTAssertEqual(summaries[63]?.investigations, 1)
        XCTAssertEqual(summaries[4]?.investigations, 1)
    }

    func testOpenF1LocationDecoding() throws {
        let json = """
        [{"date":"2026-12-06T13:25:00.131000+00:00","session_key":11436,"y":2087,"z":-222,"driver_number":3,"meeting_key":1302,"x":1842}]
        """.data(using: .utf8)!
        let points = try APIClient.decoder.decode([LocationUpdate].self, from: json)
        XCTAssertEqual(points.count, 1)
        XCTAssertEqual(points.first?.driverNumber, 3)
        XCTAssertEqual(points.first?.x, 1842)
        XCTAssertEqual(points.first?.y, 2087)
        XCTAssertEqual(points.first?.z, -222)
    }
}
