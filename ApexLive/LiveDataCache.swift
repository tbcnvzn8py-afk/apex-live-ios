import Foundation

struct LiveDataCache {
    private(set) var positions = Set<PositionUpdate>()
    private(set) var intervals: [Int: IntervalUpdate] = [:]
    private(set) var laps: [Int: LapUpdate] = [:]
    private(set) var raceControl: [String: RaceControlMessage] = [:]
    private(set) var teamRadio: [String: TeamRadioMessage] = [:]
    private(set) var weather: WeatherSample?

    var lastPositionDate: Date? { positions.map(\.date).max() }
    var lastIntervalDate: Date? { intervals.values.map(\.date).max() }
    var lastLapDate: Date? { laps.values.compactMap(\.dateStart).max() }
    var lastRaceControlDate: Date? { raceControl.values.map(\.date).max() }
    var lastTeamRadioDate: Date? { teamRadio.values.map(\.date).max() }
    var lastWeatherDate: Date? { weather?.date }

    var sortedRaceControl: [RaceControlMessage] {
        raceControl.values.sorted { $0.date > $1.date }
    }
    var sortedTeamRadio: [TeamRadioMessage] {
        teamRadio.values.sorted { $0.date > $1.date }
    }

    mutating func merge(positions values: [PositionUpdate]) {
        positions.formUnion(values)
    }

    mutating func merge(intervals values: [IntervalUpdate]) {
        for value in values {
            if let old = intervals[value.driverNumber], old.date > value.date { continue }
            intervals[value.driverNumber] = value
        }
    }

    mutating func merge(laps values: [LapUpdate]) {
        for value in values {
            let date = value.dateStart ?? .distantPast
            if let old = laps[value.driverNumber], (old.dateStart ?? .distantPast) > date { continue }
            laps[value.driverNumber] = value
        }
    }

    mutating func merge(raceControl values: [RaceControlMessage]) {
        for value in values { raceControl[value.id] = value }
    }

    mutating func merge(teamRadio values: [TeamRadioMessage]) {
        for value in values { teamRadio[value.id] = value }
    }

    mutating func merge(weather values: [WeatherSample]) {
        guard let latest = values.max(by: { $0.date < $1.date }) else { return }
        if let current = weather, latest.date < current.date { return }
        weather = latest
    }

    mutating func restore(_ snapshot: LiveSnapshot) {
        reset()
        positions = Set(snapshot.positions ?? [])
        intervals = snapshot.intervals.reduce(into: [:]) { result, value in
            if let old = result[value.driverNumber], old.date > value.date { return }
            result[value.driverNumber] = value
        }
        laps = snapshot.laps.reduce(into: [:]) { result, value in
            if let old = result[value.driverNumber], (old.dateStart ?? .distantPast) > (value.dateStart ?? .distantPast) { return }
            result[value.driverNumber] = value
        }
        raceControl = snapshot.messages.reduce(into: [:]) { result, value in
            result[value.id] = value
        }
        teamRadio = (snapshot.teamRadio ?? []).reduce(into: [:]) { result, value in
            result[value.id] = value
        }
        weather = snapshot.weather
    }

    mutating func reset() {
        positions.removeAll()
        intervals.removeAll()
        laps.removeAll()
        raceControl.removeAll()
        teamRadio.removeAll()
        weather = nil
    }
}
