import SwiftUI

struct WeekendResultsView: View {
    let race: Race?
    let sessions: [OpenF1Session]
    @StateObject private var model = ResultsViewModel()
    @State private var selection = 0
    @State private var showSchedule = false

    private var hasSprint: Bool {
        race?.hasSprint == true || sessions.contains { $0.sessionName == "Sprint" }
    }

    var body: some View {
        VStack(spacing: 12) {
            if let race {
                Picker("结果类型", selection: $selection) {
                    Text("正赛").tag(0)
                    Text("排位赛").tag(1)
                    if hasSprint { Text("冲刺赛").tag(2) }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal, 16)

                if let error = model.errorMessage {
                    HStack {
                        Text(error).font(.caption).foregroundStyle(Color.pitGrey)
                        Spacer()
                        Button("重试") { Task { await model.load(race: race, force: true) } }
                            .font(.caption.weight(.bold))
                    }
                    .padding(.horizontal, 16)
                }

                if model.isLoading && model.raceResults.isEmpty && model.qualifyingResults.isEmpty {
                    ProgressView().tint(.redline).padding(35)
                } else {
                    resultContent(race: race)
                }

                if !sessions.isEmpty {
                    DisclosureGroup("周末三天安排", isExpanded: $showSchedule) {
                        VStack(spacing: 0) {
                            ForEach(sessions) { session in
                                HStack {
                                    Text(session.localizedName).foregroundStyle(Color.timingWhite)
                                    Spacer()
                                    Text(TimingFormat.shortDate(session.dateStart))
                                    Text(session.status()).foregroundStyle(session.isLive() ? Color.redline : Color.pitGrey)
                                }
                                .font(.caption)
                                .padding(.vertical, 8)
                                Divider().overlay(Color.white.opacity(0.06))
                            }
                        }
                        .padding(.top, 8)
                    }
                    .padding(14)
                    .background(Color.rubber.opacity(0.55), in: RoundedRectangle(cornerRadius: 14))
                    .padding(.horizontal, 16)
                }
            } else {
                EmptyState(title: "未找到对应分站", message: "赛季日历同步后即可查看比赛结果。")
            }
        }
        .task(id: race?.id) {
            guard let race else { return }
            selection = 0
            showSchedule = !race.isFinished()
            await model.load(race: race, force: true)
        }
    }

    @ViewBuilder
    private func resultContent(race: Race) -> some View {
        switch selection {
        case 0:
            RaceResultsList(results: model.raceResults, emptyText: race.isFinished() ? "正赛结果尚未发布。" : "正赛尚未结束，完赛后会显示结果。")
        case 1:
            QualifyingResultsList(results: model.qualifyingResults)
        default:
            RaceResultsList(results: model.sprintResults, emptyText: "本站没有冲刺赛，或结果尚未发布。")
        }
    }
}

struct WeekendScheduleList: View {
    let sessions: [(String, EventTime)]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(sessions.indices, id: \.self) { index in
                let item = sessions[index]
                HStack {
                    Text(item.0).foregroundStyle(Color.pitGrey)
                    Spacer()
                    Text(TimingFormat.fullDate(item.1.value)).monospacedDigit()
                }
                .font(.caption)
                .padding(.vertical, 8)
                Divider().overlay(Color.white.opacity(0.06))
            }
        }
    }
}
