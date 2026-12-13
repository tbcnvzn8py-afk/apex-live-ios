import SwiftUI

struct NextWeekendCard: View {
    let weekend: RaceWeekend

    var body: some View {
        TimelineView(.periodic(from: .now, by: 30)) { context in
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(weekend.isTesting ? "季前测试" : weekend.isLive ? "正在进行" : "下一站")
                        .font(.subheadline.weight(.bold)).foregroundStyle(Color.redline)
                    Spacer()
                    Text(weekend.dateRangeText)
                        .font(.caption.monospacedDigit()).foregroundStyle(Color.pitGrey)
                }
                Text(weekend.title)
                    .font(.system(size: 25, weight: .bold, design: .rounded))
                    .lineLimit(2).minimumScaleFactor(0.8)
                Text(weekend.circuitChineseName)
                    .font(.subheadline).foregroundStyle(Color.pitGrey)
                HStack(alignment: .bottom) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(TimingFormat.fullDate(weekend.representativeSession?.dateStart))
                            .font(.caption.weight(.semibold))
                        Text("设备本地时间").font(.caption2).foregroundStyle(Color.pitGrey)
                    }
                    Spacer()
                    Text(TimingFormat.countdown(to: weekend.representativeSession?.dateStart, from: context.date))
                        .font(.system(size: 18, weight: .heavy, design: .rounded)).monospacedDigit()
                }
            }
        }
        .padding(18)
        .background {
            ZStack {
                Color.rubber
                HStack {
                    Spacer()
                    TrackMapView(circuitName: weekend.circuitName, remoteURL: weekend.meeting?.circuitImage)
                        .frame(width: 180, height: 130).blendMode(.screen).opacity(0.25)
                }
                .padding(.leading, 155)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}

struct WeekendCalendarRow: View {
    let weekend: RaceWeekend
    let races: [Race]
    let isNext: Bool
    @State private var expanded = false

    private var matchingRace: Race? { RaceMatching.race(for: weekend, in: races) }
    private var status: String {
        if weekend.isLive { return "进行中" }
        if weekend.isFinished { return "已结束" }
        if isNext { return weekend.isTesting ? "下一项" : "下一站" }
        return weekend.isTesting ? "测试" : matchingRace.map { "R\($0.round)" } ?? "F1"
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { expanded.toggle() }
            } label: {
                HStack(spacing: 10) {
                    VStack(spacing: 2) {
                        Text(TimingFormat.dayNumber(weekend.dateStart))
                            .font(.system(size: 23, weight: .black, design: .rounded))
                        Text(TimingFormat.weekdayShort(weekend.dateStart))
                            .font(.caption2).foregroundStyle(Color.pitGrey)
                    }
                    .frame(width: 52)
                    Rectangle().fill(isNext ? Color.redline : Color.white.opacity(0.14))
                        .frame(width: 3, height: 42)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(weekend.title)
                            .font(.headline).foregroundStyle(Color.timingWhite)
                            .lineLimit(2).minimumScaleFactor(0.85)
                        Text(weekend.circuitChineseName)
                            .font(.caption).foregroundStyle(Color.pitGrey).lineLimit(1)
                    }
                    Spacer(minLength: 3)
                    VStack(alignment: .trailing, spacing: 5) {
                        Text(status).font(.caption.weight(.semibold))
                            .foregroundStyle(weekend.isLive || isNext ? Color.redline : Color.pitGrey)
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
                    TrackMapView(circuitName: weekend.circuitName, remoteURL: weekend.meeting?.circuitImage)
                        .frame(height: 135).padding(.horizontal, 24).padding(.top, 6)
                    OpenF1ScheduleList(sessions: weekend.sessions)
                    NavigationLink {
                        ScrollView {
                            WeekendResultsView(race: matchingRace, sessions: weekend.sessions)
                                .padding(.top, 12)
                        }
                        .background(Color.carbon.ignoresSafeArea())
                        .navigationTitle(weekend.title)
                    } label: {
                        Label(
                            weekend.isTesting ? "查看完整测试日程" : "查看比赛结果与日程",
                            systemImage: weekend.isTesting ? "calendar" : "flag.checkered"
                        )
                        .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .padding(.horizontal, 14).padding(.bottom, 6)
                }
                .padding(.bottom, 12)
                .background(Color.black.opacity(0.20))
                .transition(.opacity)
            }
        }
    }
}
