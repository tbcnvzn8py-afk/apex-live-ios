import Foundation

@MainActor
final class SeasonViewModel: ObservableObject {
    @Published private(set) var races: [Race] = []
    @Published private(set) var drivers: [DriverStanding] = []
    @Published private(set) var constructors: [ConstructorStanding] = []
    @Published private(set) var season = ""
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let client = APIClient()
    private var hasLoaded = false
    private var lastLoadedAt: Date?

    var nextRace: Race? {
        races.first { ($0.estimatedEndDate ?? .distantPast) > Date() }
    }

    #if DEBUG
    static func mock() -> SeasonViewModel {
        let model = SeasonViewModel()
        model.races = UITestData.races
        model.drivers = UITestData.driverStandings
        model.constructors = UITestData.constructorStandings
        model.season = "2026"
        model.hasLoaded = true
        model.lastLoadedAt = Date()
        return model
    }
    #endif

    func loadIfNeeded() {
        guard !isLoading else { return }
        if hasLoaded, let lastLoadedAt, Date().timeIntervalSince(lastLoadedAt) < 6 * 3600 { return }
        Task { await load() }
    }

    func load() async {
        guard !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        let nextYear = Calendar.current.component(.year, from: Date()) + 1
        async let calendar: CalendarResponse? = try? await client.jolpica("current.json")
        async let nextCalendar: CalendarResponse? = try? await client.jolpica("\(nextYear).json")
        async let driverResult: DriverStandingsResponse? = try? await client.jolpica("current/driverstandings.json")
        async let constructorResult: ConstructorStandingsResponse? = try? await client.jolpica("current/constructorstandings.json")
        let (calendarData, nextCalendarData, driverData, constructorData) = await (calendar, nextCalendar, driverResult, constructorResult)

        let currentRaces = calendarData?.MRData.RaceTable.Races ?? []
        let nextRaces = nextCalendarData?.MRData.RaceTable.Races ?? []
        if !nextRaces.isEmpty, currentRaces.isEmpty || currentRaces.allSatisfy({ $0.isFinished() }) {
            races = nextRaces.sorted { ($0.startDate ?? .distantFuture) < ($1.startDate ?? .distantFuture) }
            season = nextCalendarData?.MRData.RaceTable.season ?? String(nextYear)
        } else if let calendarData {
            races = currentRaces.sorted { ($0.startDate ?? .distantFuture) < ($1.startDate ?? .distantFuture) }
            season = calendarData.MRData.RaceTable.season
        }
        if let driverData {
            drivers = driverData.MRData.StandingsTable.StandingsLists.first?.DriverStandings ?? []
        }
        if let constructorData {
            constructors = constructorData.MRData.StandingsTable.StandingsLists.first?.ConstructorStandings ?? []
        }

        let successCount = [calendarData != nil || nextCalendarData != nil, driverData != nil, constructorData != nil].filter { $0 }.count
        if successCount == 0 {
            errorMessage = "赛季服务暂时不可用，请稍后重试。"
            return
        }
        hasLoaded = true
        lastLoadedAt = Date()
        errorMessage = successCount == 3 ? nil : "部分赛季数据未能更新，其余内容仍可使用。"
    }
}
