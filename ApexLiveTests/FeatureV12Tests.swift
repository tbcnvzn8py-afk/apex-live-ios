import XCTest
@testable import ApexLive

final class FeatureV12Tests: XCTestCase {
    private func driver(_ number: Int, _ acronym: String) -> OpenF1Driver {
        OpenF1Driver(
            sessionKey: 1, driverNumber: number, broadcastName: acronym,
            fullName: "Driver \(acronym)", nameAcronym: acronym,
            teamName: "McLaren", teamColour: "F47600",
            firstName: "Driver", lastName: acronym, headshotURL: "https://example.com/\(acronym).png"
        )
    }

    private func session() -> OpenF1Session {
        OpenF1Session(
            sessionKey: 9, sessionType: "Race", sessionName: "Race",
            dateStart: Date(timeIntervalSince1970: 1_000), dateEnd: Date(timeIntervalSince1970: 4_600),
            meetingKey: 3, circuitKey: 70, circuitShortName: "Yas Marina Circuit",
            countryCode: "UAE", countryName: "United Arab Emirates",
            location: "Yas Marina", year: 2026, isCancelled: false
        )
    }

    func testChineseNamesSearchAndRaceControlSummary() {
        XCTAssertEqual(F1Localization.driver("NOR"), "兰多·诺里斯")
        XCTAssertEqual(F1Localization.team("Haas F1 Team"), "哈斯")
        XCTAssertEqual(F1Localization.circuit("Yas Marina Circuit"), "亚斯码头赛道")
        XCTAssertEqual(F1Localization.raceControlSummary("BLACK AND WHITE FLAG FOR CAR 63"), "黑白旗警告")
        let rows = TimingEngine.build(drivers: [driver(1, "NOR")], positions: [], intervals: [], laps: [], stints: [])
        XCTAssertEqual(TimingEngine.filter(rows, query: "诺里斯", favoritesOnly: false, favorites: []).count, 1)
        XCTAssertEqual(TimingEngine.filter(rows, query: "迈凯伦", favoritesOnly: false, favorites: []).count, 1)
    }

    func testOfficialMediaCatalogAndMeetingDecoding() throws {
        XCTAssertEqual(
            MediaCatalog.teamLogoURL(teamName: "McLaren")?.absoluteString,
            "https://media.formula1.com/image/upload/c_lfill,w_440/q_auto/v1740000001/common/f1/2026/mclaren/2026mclarenlogowhite.webp"
        )
        XCTAssertEqual(MediaCatalog.teamKey("Red Bull"), "redbullracing")
        XCTAssertEqual(MediaCatalog.teamKey("RB F1 Team"), "racingbulls")
        XCTAssertEqual(MediaCatalog.teamAssetName("Audi"), "team_audi")
        XCTAssertEqual(MediaCatalog.teamAssetName("Cadillac F1 Team"), "team_cadillac")
        XCTAssertEqual(F1Localization.nationalityFlag("British"), "🇬🇧")
        let remote = "https://example.com/track.png"
        XCTAssertEqual(MediaCatalog.trackImageURL(circuitName: "Yas Marina Circuit", remoteURL: remote)?.absoluteString, remote)
        XCTAssertTrue(MediaCatalog.trackImageURL(circuitName: "Yas Marina Circuit")?.absoluteString.contains("Abu%20Dhabi") == true)

        let json = """
        [{"meeting_key":1302,"meeting_name":"Abu Dhabi Grand Prix","meeting_official_name":"FORMULA 1 ABU DHABI 2026","country_code":"UAE","country_name":"United Arab Emirates","country_flag":"https://example.com/flag.png","circuit_key":70,"circuit_short_name":"Yas Marina Circuit","circuit_type":"Permanent","circuit_info_url":"https://example.com/info","circuit_image":"https://example.com/track.png"}]
        """.data(using: .utf8)!
        let meetings = try APIClient.decoder.decode([OpenF1Meeting].self, from: json)
        XCTAssertEqual(meetings.first?.circuitImage, "https://example.com/track.png")
        XCTAssertEqual(meetings.first?.circuitInfoURL, "https://example.com/info")
    }

    @available(iOS 16.1, *)
    func testLiveActivitySnapshotUsesChineseAndTopFive() {
        let drivers = [driver(1, "NOR"), driver(3, "VER"), driver(81, "PIA"), driver(16, "LEC"), driver(44, "HAM"), driver(63, "RUS")]
        let now = Date()
        let positions = drivers.enumerated().map {
            PositionUpdate(date: now, driverNumber: $0.element.driverNumber, position: $0.offset + 1)
        }
        let rows = TimingEngine.build(drivers: drivers, positions: positions, intervals: [], laps: [], stints: [])
        let state = LiveActivitySnapshot.make(session: session(), rows: rows)
        XCTAssertEqual(state.drivers.count, 5)
        XCTAssertEqual(state.drivers.first?.chineseName, "兰多·诺里斯")
        XCTAssertEqual(state.circuitName, "亚斯码头赛道")
        XCTAssertEqual(state.sessionName, "正赛")
        XCTAssertFalse(state.isLive)
        XCTAssertEqual(state.drivers.first?.gap, "领跑者")
    }
}
