import SwiftUI

struct CalendarView: View {
    @EnvironmentObject private var model: SeasonViewModel
    @State private var filter = 0

    private var filteredRaces: [Race] {
        switch filter {
        case 1: return model.races.filter { !$0.isFinished() }
        case 2: return model.races.filter { $0.isFinished() }
        default: return model.races
        }
    }

    private var monthGroups: [RaceMonth] {
        let grouped = Dictionary(grouping: filteredRaces) { race -> String in
            guard let date = race.startDate else { return "9999-99" }
            let parts = Calendar.current.dateComponents([.year, .month], from: date)
            return String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
        }
        return grouped.keys.sorted().map { key in
            let races = grouped[key] ?? []
            let title = races.first?.startDate.map(TimingFormat.monthTitle) ?? "时间待定"
            return RaceMonth(id: key, title: title, races: races)
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 16) {
                    VStack(spacing: 10) {
                        HStack {
                            Text(model.season.isEmpty ? "本赛季" : "\(model.season) 赛季")
                                .font(.title2.weight(.bold))
                            Spacer()
                            Text("\(model.races.filter { $0.isFinished() }.count) / \(model.races.count) 站")
                                .font(.subheadline.monospacedDigit()).foregroundStyle(Color.pitGrey)
                        }
                        ProgressView(value: Double(model.races.filter { $0.isFinished() }.count), total: max(1, Double(model.races.count)))
                            .tint(.redline)
                    }
                    .padding(.horizontal, 16).padding(.top, 8)

                    if filter != 2, let next = model.nextRace {
                        NextRaceCard(race: next).padding(.horizontal, 16)
                    }
                    if let error = model.errorMessage {
                        ErrorBanner(message: error) { Task { await model.load() } }
                            .padding(.horizontal, 16)
                    }

                    Picker("赛程筛选", selection: $filter) {
                        Text("全部").tag(0)
                        Text("未赛").tag(1)
                        Text("已赛").tag(2)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)

                    if model.isLoading && model.races.isEmpty {
                        ProgressView().tint(.redline).padding(50)
                    } else if monthGroups.isEmpty {
                        EmptyState(title: "没有符合条件的分站", message: "切换筛选或稍后重新加载。", action: { Task { await model.load() } })
                    } else {
                        ForEach(monthGroups) { month in
                            VStack(alignment: .leading, spacing: 8) {
                                Text(month.title).font(.title3.weight(.bold)).padding(.horizontal, 16)
                                LazyVStack(spacing: 0) {
                                    ForEach(month.races) { race in
                                        RaceRow(race: race, isNext: race.id == model.nextRace?.id)
                                        Divider().overlay(Color.white.opacity(0.07)).padding(.leading, 82)
                                    }
                                }
                                .background(Color.rubber.opacity(0.48))
                                .clipShape(RoundedRectangle(cornerRadius: 20))
                                .padding(.horizontal, 12)
                            }
                        }
                    }
                    Text("时间按设备时区显示 · 点击分站查看赛道与结果")
                        .font(.caption2).foregroundStyle(Color.pitGrey).padding(.vertical, 8)
                }
            }
            .background(Color.carbon.ignoresSafeArea())
            .navigationTitle("赛程")
            .toolbarBackground(Color.carbon, for: .navigationBar)
            .refreshable { await model.load() }
            .task { model.loadIfNeeded() }
        }
    }
}

struct NextRaceCard: View {
    let race: Race

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(race.isOngoing(at: context.date) ? "正在进行" : "下一站")
                        .font(.subheadline.weight(.bold)).foregroundStyle(Color.redline)
                    Spacer()
                    Text("R\(race.round)").font(.caption.monospacedDigit()).foregroundStyle(Color.pitGrey)
                }
                Text(race.chineseName).font(.system(size: 28, weight: .black, design: .rounded))
                Text(race.Circuit.chineseName).font(.subheadline).foregroundStyle(Color.pitGrey)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(TimingFormat.fullDate(race.startDate)).font(.caption.weight(.semibold))
                        Text("设备本地时间").font(.caption2).foregroundStyle(Color.pitGrey)
                    }
                    Spacer()
                    Text(TimingFormat.countdown(to: race.startDate, from: context.date))
                        .font(.system(size: 19, weight: .heavy, design: .rounded)).monospacedDigit()
                }
            }
        }
        .padding(18)
        .background {
            ZStack {
                Color.rubber
                HStack {
                    Spacer()
                    TrackMapView(circuitName: race.Circuit.circuitName)
                        .frame(width: 180, height: 130).blendMode(.screen).opacity(0.27)
                }.padding(.leading, 155)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }
}

struct RaceMonth: Identifiable {
    let id: String
    let title: String
    let races: [Race]
}

struct RaceRow: View {
    let race: Race
    let isNext: Bool
    @State private var expanded = false

    private var status: String {
        if race.isOngoing() { return "进行中" }
        if race.isFinished() { return "已结束" }
        return isNext ? "下一站" : "R\(race.round)"
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
            } label: {
                HStack(spacing: 10) {
                    VStack(spacing: 2) {
                        Text(TimingFormat.dayNumber(race.startDate))
                            .font(.system(size: 23, weight: .black, design: .rounded))
                            .lineLimit(1).minimumScaleFactor(1)
                        Text(TimingFormat.weekdayShort(race.startDate))
                            .font(.caption2).foregroundStyle(Color.pitGrey).lineLimit(1)
                    }
                    .frame(width: 52)
                    Rectangle().fill(isNext ? Color.redline : Color.white.opacity(0.14))
                        .frame(width: 3, height: 42)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(race.chineseName).font(.headline).foregroundStyle(Color.timingWhite).lineLimit(2)
                        Text(race.Circuit.chineseName)
                            .font(.caption).foregroundStyle(Color.pitGrey).lineLimit(1)
                    }
                    Spacer(minLength: 3)
                    VStack(alignment: .trailing, spacing: 5) {
                        Text(status).font(.caption.weight(.semibold))
                            .foregroundStyle(race.isOngoing() || isNext ? Color.redline : Color.pitGrey)
                        Image(systemName: expanded ? "chevron.up" : "chevron.down")
                            .font(.caption2).foregroundStyle(Color.pitGrey)
                    }
                }
                .padding(.horizontal, 12).padding(.vertical, 13)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if expanded {
                VStack(spacing: 12) {
                    TrackMapView(circuitName: race.Circuit.circuitName)
                        .frame(height: 135).padding(.horizontal, 24).padding(.top, 6)
                    Text(race.Circuit.chineseName).font(.subheadline.weight(.semibold))
                    WeekendScheduleList(sessions: race.sessions)
                    NavigationLink {
                        ScrollView {
                            WeekendResultsView(race: race, sessions: [])
                                .padding(.top, 12)
                        }
                        .background(Color.carbon.ignoresSafeArea())
                        .navigationTitle("\(race.chineseName)结果")
                    } label: {
                        Label("查看比赛结果", systemImage: "flag.checkered")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.bottom, 6)
                }
                .padding(.horizontal, 14).padding(.bottom, 12)
                .background(Color.black.opacity(0.20))
                .transition(.opacity)
            }
        }
    }
}
