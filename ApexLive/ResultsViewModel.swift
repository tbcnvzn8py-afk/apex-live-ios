import Foundation

@MainActor
final class ResultsViewModel: ObservableObject {
    @Published private(set) var raceResults: [RaceResult] = []
    @Published private(set) var qualifyingResults: [QualifyingResult] = []
    @Published private(set) var sprintResults: [RaceResult] = []
    @Published private(set) var isLoading = false
    @Published var errorMessage: String?

    private let client = APIClient()
    private var loadedRaceID: String?

    func load(race: Race, force: Bool = false) async {
        #if DEBUG
        if UITestMode.enabled {
            raceResults = UITestData.raceResults
            qualifyingResults = UITestData.qualifyingResults
            sprintResults = []
            loadedRaceID = race.id
            errorMessage = nil
            isLoading = false
            return
        }
        #endif
        guard !isLoading, force || loadedRaceID != race.id else { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        let prefix = "\(race.season)/\(race.round)"
        async let raceData: RaceResultsResponse? = try? await client.jolpica("\(prefix)/results.json")
        async let qualifyingData: QualifyingResultsResponse? = try? await client.jolpica("\(prefix)/qualifying.json")
        async let sprintData: SprintResultsResponse? = loadSprint(race: race)
        let (raceResult, qualifyingResult, sprintResult) = await (raceData, qualifyingData, sprintData)

        raceResults = raceResult?.MRData.RaceTable.Races.first?.Results ?? []
        qualifyingResults = qualifyingResult?.MRData.RaceTable.Races.first?.QualifyingResults ?? []
        sprintResults = sprintResult?.MRData.RaceTable.Races.first?.SprintResults ?? []
        loadedRaceID = raceResult == nil && qualifyingResult == nil && sprintResult == nil ? nil : race.id

        if raceResult == nil && qualifyingResult == nil && sprintResult == nil {
            errorMessage = "比赛结果暂时无法加载，请稍后重试。"
        } else if raceResult == nil || qualifyingResult == nil {
            errorMessage = "部分结果尚未发布或暂时无法加载。"
        }
    }

    private func loadSprint(race: Race) async -> SprintResultsResponse? {
        guard race.hasSprint else { return nil }
        return try? await client.jolpica("\(race.season)/\(race.round)/sprint.json")
    }
}
