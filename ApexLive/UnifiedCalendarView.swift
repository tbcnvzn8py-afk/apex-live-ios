import SwiftUI

struct UnifiedCalendarView: View {
    @EnvironmentObject private var model: SeasonViewModel
    @EnvironmentObject private var liveModel: LiveViewModel
    @State private var filter = 0
    @State private var selectedYear: Int?

    private var allWeekends: [RaceWeekend] {
        liveModel.weekends.sorted { $0.dateStart < $1.dateStart }
    }
    private var yearOptions: [Int] {
        Array(Set(allWeekends.map(\.year))).sorted(by: >)
    }
    private var preferredYear: Int {
        allWeekends.first(where: { !$0.isFinished })?.year ?? yearOptions.first ?? 0
    }
    private var displayYear: Int { selectedYear ?? preferredYear }
    private var displayWeekends: [RaceWeekend] {
        allWeekends.filter { $0.year == displayYear }
    }
    private var filteredWeekends: [RaceWeekend] {
        switch filter {
        case 1: return displayWeekends.filter { !$0.isFinished }
        case 2: return displayWeekends.filter { $0.isFinished }
        default: return displayWeekends
        }
    }
    private var nextWeekend: RaceWeekend? {
        displayWeekends.first { !$0.isFinished }
    }
    private var monthGroups: [WeekendMonth] {
        let grouped = Dictionary(grouping: filteredWeekends) { weekend -> String in
            let parts = Calendar.current.dateComponents([.year, .month], from: weekend.dateStart)
            return String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
        }
        return grouped.keys.sorted().map { key in
            let weekends = grouped[key] ?? []
            return WeekendMonth(
                id: key, title: weekends.first.map { TimingFormat.monthTitle($0.dateStart) } ?? "时间待定",
                weekends: weekends
            )
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    if allWeekends.isEmpty {
                        legacyCalendar
                    } else {
                        header
                        if filter != 2, let nextWeekend {
                            NextWeekendCard(weekend: nextWeekend).padding(.horizontal, 16)
                        }
                        if let error = liveModel.errorMessage {
                            ErrorBanner(message: error) { Task { await liveModel.refreshSeasonCalendar(force: true) } }
                                .padding(.horizontal, 16)
                        }
                        Picker("赛程筛选", selection: $filter) {
                            Text("全部").tag(0)
                            Text("未赛").tag(1)
                            Text("已赛").tag(2)
                        }
                        .pickerStyle(.segmented)
                        .padding(.horizontal, 16)

                        if monthGroups.isEmpty {
                            EmptyState(
                                title: "没有符合条件的场次",
                                message: "切换筛选或稍后重新加载。",
                                action: { Task { await liveModel.refreshSeasonCalendar(force: true) } }
                            )
                        } else {
                            ForEach(monthGroups) { month in
                                VStack(alignment: .leading, spacing: 8) {
                                    Text(month.title).font(.title3.weight(.bold)).padding(.horizontal, 16)
                                    LazyVStack(spacing: 0) {
                                        ForEach(month.weekends) { weekend in
                                            WeekendCalendarRow(
                                                weekend: weekend, races: model.races,
                                                isNext: weekend.id == nextWeekend?.id
                                            )
                                            Divider().overlay(Color.white.opacity(0.07)).padding(.leading, 82)
                                        }
                                    }
                                    .background(Color.rubber.opacity(0.48))
                                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                                    .padding(.horizontal, 12)
                                }
                            }
                        }
                    }
                    Text("季前测试、练习、排位与正赛全部显示 · 时间按设备时区")
                        .font(.caption2).foregroundStyle(Color.pitGrey).padding(.vertical, 8)
                }
            }
            .background(Color.carbon.ignoresSafeArea())
            .navigationTitle("赛程")
            .toolbarBackground(Color.carbon, for: .navigationBar)
            .refreshable {
                await model.load()
                await liveModel.refreshSeasonCalendar(force: true)
            }
            .task {
                model.loadIfNeeded()
                if liveModel.weekends.isEmpty { await liveModel.refreshSeasonCalendar() }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 10) {
            HStack {
                Menu {
                    ForEach(yearOptions, id: \.self) { year in
                        Button { selectedYear = year } label: {
                            Label("\(year) 赛历", systemImage: year == displayYear ? "checkmark" : "calendar")
                        }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Text("\(displayYear) 赛历").font(.title2.weight(.bold))
                        Image(systemName: "chevron.down").font(.caption)
                    }
                }
                Spacer()
                Text("\(displayWeekends.filter(\.isFinished).count) / \(displayWeekends.count) 项")
                    .font(.subheadline.monospacedDigit()).foregroundStyle(Color.pitGrey)
            }
            ProgressView(
                value: Double(displayWeekends.filter(\.isFinished).count),
                total: max(1, Double(displayWeekends.count))
            )
            .tint(.redline)
        }
        .padding(.horizontal, 16).padding(.top, 8)
    }

    @ViewBuilder
    private var legacyCalendar: some View {
        if model.isLoading && model.races.isEmpty {
            ProgressView().tint(.redline).padding(50)
        } else if model.races.isEmpty {
            EmptyState(
                title: "赛历加载中",
                message: "正在检查当前赛季、下一赛季和季前测试。",
                action: { Task { await liveModel.refreshSeasonCalendar(force: true) } }
            )
        } else {
            Text("\(model.season) 赛历").font(.title2.weight(.bold)).padding(.horizontal, 16)
            ForEach(model.races) { race in
                RaceRow(race: race, isNext: race.id == model.nextRace?.id).padding(.horizontal, 12)
            }
        }
    }
}

struct WeekendMonth: Identifiable {
    let id: String
    let title: String
    let weekends: [RaceWeekend]
}
