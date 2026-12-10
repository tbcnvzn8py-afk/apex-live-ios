import SwiftUI

struct CalendarView: View {
    @EnvironmentObject private var model: SeasonViewModel

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    if let next = model.nextRace {
                        NextRaceCard(race: next)
                            .padding(.horizontal, 16).padding(.top, 8)
                    }
                    if let error = model.errorMessage {
                        ErrorBanner(message: error) { Task { await model.load() } }
                            .padding(.horizontal, 16)
                    }
                    SectionTitle(title: "\(model.season.isEmpty ? "本赛季" : model.season) 赛历", trailing: model.races.isEmpty ? nil : "\(model.races.count) 站")

                    if model.isLoading && model.races.isEmpty {
                        ProgressView().tint(.redline).padding(50)
                    } else if model.races.isEmpty {
                        EmptyState(title: "赛程尚未载入", message: "检查网络后重试。", action: { Task { await model.load() } })
                    } else {
                        LazyVStack(spacing: 0) {
                            ForEach(model.races) { race in
                                RaceRow(race: race, isNext: race.id == model.nextRace?.id)
                                Divider().overlay(Color.white.opacity(0.07)).padding(.leading, 76)
                            }
                        }
                        .background(Color.rubber.opacity(0.42))
                    }
                    Text("时间均按设备当前时区显示 · Jolpica")
                        .font(.caption2).foregroundStyle(Color.pitGrey).padding(.vertical, 12)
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
                    Text("下一站").font(.subheadline.weight(.bold)).foregroundStyle(Color.redline)
                    Spacer()
                    Text("第 \(race.round) 轮").font(.caption).foregroundStyle(Color.pitGrey)
                }
                Text(race.chineseName).font(.system(size: 30, weight: .black, design: .rounded))
                Text(race.Circuit.chineseName).font(.subheadline).foregroundStyle(Color.pitGrey)
                Text(TimingFormat.countdown(to: race.startDate, from: context.date))
                    .font(.system(size: 23, weight: .heavy, design: .rounded)).monospacedDigit()
                Divider().overlay(Color.white.opacity(0.12))
                Label(TimingFormat.fullDate(race.startDate), systemImage: "flag.checkered")
                    .font(.subheadline.weight(.semibold))
                Text("设备本地时间 · \(TimeZone.current.identifier)")
                    .font(.caption2).foregroundStyle(Color.pitGrey)
            }
        }
        .padding(18)
        .background {
            ZStack {
                Color.rubber
                HStack {
                    Spacer()
                    TrackMapView(circuitName: race.Circuit.circuitName)
                        .frame(width: 190, height: 135)
                        .blendMode(.screen).opacity(0.30)
                }.padding(.leading, 140)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 18))
    }
}

struct RaceRow: View {
    let race: Race
    let isNext: Bool
    @State private var expanded = false

    private var finished: Bool { (race.startDate ?? .distantFuture) < Date() }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
            } label: {
                HStack(spacing: 12) {
                    VStack(spacing: 2) {
                        Text(TimingFormat.day(race.startDate))
                            .font(.system(size: 25, weight: .black, design: .rounded))
                        Text(TimingFormat.month(race.startDate))
                            .font(.caption2).foregroundStyle(Color.pitGrey)
                    }
                    .frame(width: 44)
                    Rectangle().fill(isNext ? Color.redline : Color.white.opacity(0.15)).frame(width: 3, height: 44)
                    VStack(alignment: .leading, spacing: 5) {
                        Text(race.chineseName).font(.headline).foregroundStyle(Color.timingWhite)
                        Text("\(race.Circuit.Location.locality) · \(race.Circuit.chineseName)")
                            .font(.caption).foregroundStyle(Color.pitGrey).lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 4) {
                        Text(isNext ? "下一站" : finished ? "已结束" : "第 \(race.round) 轮")
                            .font(.caption.weight(.semibold)).foregroundStyle(isNext ? Color.redline : Color.pitGrey)
                        Image(systemName: expanded ? "chevron.up" : "chevron.down").font(.caption2).foregroundStyle(Color.pitGrey)
                    }
                }
                .padding(.horizontal, 14).padding(.vertical, 14)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if expanded {
                VStack(spacing: 0) {
                    TrackMapView(circuitName: race.Circuit.circuitName)
                        .frame(height: 150).padding(.horizontal, 24).padding(.top, 14)
                    Text(race.Circuit.chineseName)
                        .font(.subheadline.weight(.semibold)).padding(.bottom, 10)
                    Divider().overlay(Color.white.opacity(0.08))
                    ForEach(race.sessions.indices, id: \.self) { index in
                        let item = race.sessions[index]
                        HStack {
                            Text(item.0).foregroundStyle(Color.pitGrey)
                            Spacer()
                            Text(TimingFormat.fullDate(item.1.value)).monospacedDigit()
                        }
                        .font(.caption)
                        .padding(.horizontal, 16).padding(.vertical, 8)
                    }
                }
                .padding(.vertical, 6).background(Color.black.opacity(0.22))
                .transition(.opacity)
            }
        }
    }
}
