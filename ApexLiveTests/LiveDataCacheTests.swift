import XCTest
@testable import ApexLive

final class LiveDataCacheTests: XCTestCase {
    func testPositionAndIntervalMergingDeduplicatesAndKeepsLatest() {
        let first = Date(timeIntervalSince1970: 100)
        let second = Date(timeIntervalSince1970: 200)
        var cache = LiveDataCache()
        let p1 = PositionUpdate(date: first, driverNumber: 4, position: 3)
        let p2 = PositionUpdate(date: second, driverNumber: 4, position: 2)
        cache.merge(positions: [p1])
        cache.merge(positions: [p1, p2])
        XCTAssertEqual(cache.positions.count, 2)
        XCTAssertEqual(cache.lastPositionDate, second)

        cache.merge(intervals: [IntervalUpdate(date: second, driverNumber: 4, gapToLeader: NumberOrString(number: 2), interval: nil)])
        cache.merge(intervals: [IntervalUpdate(date: first, driverNumber: 4, gapToLeader: NumberOrString(number: 5), interval: nil)])
        XCTAssertEqual(cache.intervals[4]?.gapToLeader?.number, 2)
        XCTAssertEqual(cache.lastIntervalDate, second)
    }

    func testRaceControlAndRadioIncrementalMergeStaysSorted() {
        let first = Date(timeIntervalSince1970: 100)
        let second = Date(timeIntervalSince1970: 200)
        let oldControl = RaceControlMessage(sessionKey: 1, date: first, driverNumber: nil, lapNumber: nil, category: "Flag", flag: "GREEN", scope: nil, message: "GREEN FLAG")
        let newControl = RaceControlMessage(sessionKey: 1, date: second, driverNumber: nil, lapNumber: nil, category: "Flag", flag: "RED", scope: nil, message: "RED FLAG")
        var cache = LiveDataCache()
        cache.merge(raceControl: [oldControl])
        cache.merge(raceControl: [oldControl, newControl])
        XCTAssertEqual(cache.raceControl.count, 2)
        XCTAssertEqual(cache.sortedRaceControl.first?.message, "RED FLAG")

        let oldRadio = TeamRadioMessage(meetingKey: 1, sessionKey: 1, date: first, driverNumber: 4, recordingURL: "https://example.com/old.mp3")
        let newRadio = TeamRadioMessage(meetingKey: 1, sessionKey: 1, date: second, driverNumber: 4, recordingURL: "https://example.com/new.mp3")
        cache.merge(teamRadio: [oldRadio])
        cache.merge(teamRadio: [oldRadio, newRadio])
        XCTAssertEqual(cache.teamRadio.count, 2)
        XCTAssertEqual(cache.sortedTeamRadio.first?.recordingURL, "https://example.com/new.mp3")
    }

    func testWeatherAndSnapshotRestoreKeepIncrementalCursors() {
        let first = Date(timeIntervalSince1970: 100)
        let second = Date(timeIntervalSince1970: 200)
        var cache = LiveDataCache()
        cache.merge(weather: [WeatherSample(date: first, airTemperature: 20, trackTemperature: 25, humidity: 50, rainfall: 0, windSpeed: 1)])
        cache.merge(weather: [WeatherSample(date: second, airTemperature: 21, trackTemperature: 26, humidity: 51, rainfall: 0, windSpeed: 2)])
        XCTAssertEqual(cache.weather?.trackTemperature, 26)
        XCTAssertEqual(cache.lastWeatherDate, second)

        let session = OpenF1Session(sessionKey: 1, sessionType: "Race", sessionName: "Race", dateStart: first, dateEnd: second, meetingKey: 1, circuitKey: 1, circuitShortName: "Monza", countryCode: "IT", countryName: "Italy", location: "Monza", year: 2026, isCancelled: false)
        let position = PositionUpdate(date: second, driverNumber: 4, position: 2)
        let snapshot = LiveSnapshot(session: session, sessions: [session], rows: [], messages: [], weather: cache.weather, intervals: [], laps: [], lastUpdated: second, lastDataDate: second, positions: [position])
        var restored = LiveDataCache()
        restored.restore(snapshot)
        XCTAssertEqual(restored.positions, Set([position]))
        XCTAssertEqual(restored.lastPositionDate, second)
        XCTAssertEqual(restored.weather?.trackTemperature, 26)
    }

    func testSnapshotRestoreToleratesDuplicateKeys() {
        let first = Date(timeIntervalSince1970: 100)
        let second = Date(timeIntervalSince1970: 200)
        let session = OpenF1Session(sessionKey: 1, sessionType: "Race", sessionName: "Race", dateStart: first, dateEnd: second, meetingKey: 1, circuitKey: 1, circuitShortName: "Monza", countryCode: "IT", countryName: "Italy", location: "Monza", year: 2026, isCancelled: false)
        let oldInterval = IntervalUpdate(date: first, driverNumber: 4, gapToLeader: NumberOrString(number: 4), interval: nil)
        let newInterval = IntervalUpdate(date: second, driverNumber: 4, gapToLeader: NumberOrString(number: 2), interval: nil)
        let oldLap = LapUpdate(driverNumber: 4, lapNumber: 1, dateStart: first, lapDuration: 90, durationSector1: nil, durationSector2: nil, durationSector3: nil, i1Speed: nil, i2Speed: nil, stSpeed: nil, isPitOutLap: false)
        let newLap = LapUpdate(driverNumber: 4, lapNumber: 2, dateStart: second, lapDuration: 89, durationSector1: nil, durationSector2: nil, durationSector3: nil, i1Speed: nil, i2Speed: nil, stSpeed: nil, isPitOutLap: false)
        let control = RaceControlMessage(sessionKey: 1, date: first, driverNumber: 4, lapNumber: nil, category: "Flag", flag: "BLUE", scope: nil, message: "BLUE FLAG")
        let radio = TeamRadioMessage(meetingKey: 1, sessionKey: 1, date: first, driverNumber: 4, recordingURL: "https://example.com/radio.mp3")
        let snapshot = LiveSnapshot(
            session: session, sessions: [session], rows: [], messages: [control, control], weather: nil,
            intervals: [oldInterval, newInterval, oldInterval], laps: [oldLap, newLap, oldLap],
            lastUpdated: second, lastDataDate: second, teamRadio: [radio, radio]
        )
        var cache = LiveDataCache()
        cache.restore(snapshot)
        XCTAssertEqual(cache.intervals.count, 1)
        XCTAssertEqual(cache.intervals[4]?.gapToLeader?.number, 2)
        XCTAssertEqual(cache.laps[4]?.lapNumber, 2)
        XCTAssertEqual(cache.raceControl.count, 1)
        XCTAssertEqual(cache.teamRadio.count, 1)
    }
}
