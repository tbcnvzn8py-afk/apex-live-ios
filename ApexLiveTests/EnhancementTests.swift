import XCTest
@testable import ApexLive

final class EnhancementTests: XCTestCase {
    private func driver(_ number: Int, _ acronym: String) -> OpenF1Driver {
        OpenF1Driver(
            sessionKey: 1, driverNumber: number, broadcastName: acronym,
            fullName: "Driver \(acronym)", nameAcronym: acronym,
            teamName: "McLaren", teamColour: "F47600",
            firstName: "Driver", lastName: acronym, headshotURL: nil
        )
    }

    private func session() -> OpenF1Session {
        OpenF1Session(
            sessionKey: 99, sessionType: "Race", sessionName: "Race",
            dateStart: Date(timeIntervalSince1970: 1_000), dateEnd: Date(timeIntervalSince1970: 4_600),
            meetingKey: 1, circuitKey: 1, circuitShortName: "Yas Marina",
            countryCode: "UAE", countryName: "United Arab Emirates",
            location: "Yas Marina", year: 2026, isCancelled: false
        )
    }

    func testPositionChangeSearchAndFavoriteFilter() {
        let now = Date()
        let positions = [
            PositionUpdate(date: now.addingTimeInterval(-100), driverNumber: 4, position: 5),
            PositionUpdate(date: now, driverNumber: 4, position: 2),
            PositionUpdate(date: now, driverNumber: 1, position: 1)
        ]
        let rows = TimingEngine.build(
            drivers: [driver(4, "NOR"), driver(1, "VER")],
            positions: positions, intervals: [], laps: [], stints: []
        )
        XCTAssertEqual(rows.first(where: { $0.driver.driverNumber == 4 })?.positionChange, 3)
        XCTAssertEqual(rows.first(where: { $0.driver.driverNumber == 1 })?.positionChange, 0)
        XCTAssertEqual(TimingEngine.filter(rows, query: "nor", favoritesOnly: false, favorites: []).count, 1)
        XCTAssertEqual(TimingEngine.filter(rows, query: "mclaren", favoritesOnly: false, favorites: []).count, 2)
        XCTAssertEqual(TimingEngine.filter(rows, query: "", favoritesOnly: true, favorites: [4]).first?.driver.driverNumber, 4)
    }

    func testCountdownFormatting() {
        let now = Date(timeIntervalSince1970: 10_000)
        XCTAssertEqual(TimingFormat.countdown(to: now.addingTimeInterval(90_061), from: now), "还有 1 天 1 小时")
        XCTAssertEqual(TimingFormat.countdown(to: now.addingTimeInterval(3_720), from: now), "还有 1 小时 2 分钟")
        XCTAssertEqual(TimingFormat.countdown(to: now.addingTimeInterval(-1), from: now), "即将开始")
    }

    func testDiskCacheRoundTrip() async throws {
        let directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let file = directory.appendingPathComponent("snapshot.json")
        let store = LiveCacheStore(fileURL: file)
        let current = session()
        let rows = TimingEngine.build(drivers: [driver(4, "NOR")], positions: [], intervals: [], laps: [], stints: [])
        let snapshot = LiveSnapshot(
            session: current, sessions: [current], rows: rows, messages: [], weather: nil,
            intervals: [], laps: [], lastUpdated: Date(timeIntervalSince1970: 2_000), lastDataDate: nil
        )
        try await store.save(snapshot)
        let restored = await store.load()
        XCTAssertEqual(restored?.session.sessionKey, 99)
        XCTAssertEqual(restored?.rows.first?.driver.nameAcronym, "NOR")
        XCTAssertEqual(restored?.lastUpdated, Date(timeIntervalSince1970: 2_000))
        await store.clear()
        let cleared = await store.load()
        XCTAssertNil(cleared)
        try? FileManager.default.removeItem(at: directory)
    }

    @MainActor
    func testFavoritesPersistAcrossViewModels() {
        let suite = "ApexLiveTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        let first = LiveViewModel(defaults: defaults, cacheStore: LiveCacheStore(fileURL: file))
        XCTAssertTrue(first.autoRefresh)
        XCTAssertEqual(first.liveRefreshInterval, 10)
        first.toggleFavorite(4)
        first.liveRefreshInterval = 20
        first.stopPolling()

        let second = LiveViewModel(defaults: defaults, cacheStore: LiveCacheStore(fileURL: file))
        XCTAssertTrue(second.isFavorite(4))
        XCTAssertEqual(second.liveRefreshInterval, 20)
        second.toggleFavorite(4)
        XCTAssertFalse(second.isFavorite(4))
        second.stopPolling()
    }
}
