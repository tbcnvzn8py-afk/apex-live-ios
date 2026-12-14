import SwiftUI

struct LeaderboardRow: View {
    let entry: LeaderboardEntry
    var isFavorite = false
    var warningCount = 0
    var investigationCount = 0
    var penaltyCount = 0
    var deletedLapCount = 0

    var body: some View {
        VStack(spacing: 7) {
            HStack(spacing: 10) {
                VStack(spacing: 1) {
                    Text(entry.position == 999 ? "—" : "\(entry.position)")
                        .font(.system(size: 25, weight: .black, design: .rounded))
                        .foregroundStyle(entry.position <= 3 ? Color.timingWhite : Color.pitGrey)
                    if let change = entry.positionChange, change != 0 {
                        HStack(spacing: 1) {
                            Image(systemName: change > 0 ? "arrow.up" : "arrow.down")
                            Text("\(abs(change))")
                        }
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(change > 0 ? Color.green : Color.redline)
                    }
                }
                .monospacedDigit().frame(width: 30)
                Rectangle().fill(Color(hex: entry.teamColor))
                    .frame(width: 3, height: 39)
                DriverAvatar(driver: entry.driver, size: 38)
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 5) {
                        Text(entry.driver.nameAcronym)
                            .font(.headline.weight(.heavy)).foregroundStyle(Color.timingWhite)
                        if isFavorite {
                            Image(systemName: "star.fill").font(.caption2).foregroundStyle(Color.redline)
                        }
                    }
                    VStack(alignment: .leading, spacing: 1) {
                        Text(entry.driver.chineseName)
                            .font(.caption).foregroundStyle(Color.pitGrey)
                            .lineLimit(1).minimumScaleFactor(0.8)
                        Text(entry.driver.teamChineseName)
                            .font(.caption2).foregroundStyle(Color.pitGrey.opacity(0.8))
                            .lineLimit(1).minimumScaleFactor(0.8)
                    }
                }
                Spacer(minLength: 5)
                VStack(alignment: .trailing, spacing: 4) {
                    HStack(spacing: 5) {
                        Text("头车").font(.caption2).foregroundStyle(Color.pitGrey)
                        Text(TimingFormat.gap(entry.gapToLeader, position: entry.position))
                            .font(.system(.subheadline, design: .monospaced).weight(.bold))
                            .foregroundStyle(entry.position == 1 ? Color.redline : Color.timingWhite)
                    }
                    HStack(spacing: 5) {
                        Text("前车").font(.caption2).foregroundStyle(Color.pitGrey)
                        Text(TimingFormat.intervalValue(entry.interval))
                            .font(.caption.monospacedDigit().weight(.semibold))
                            .foregroundStyle(Color.timingWhite)
                    }
                    HStack(spacing: 4) {
                        Image(systemName: "exclamationmark.triangle.fill")
                        Text("警告 \(warningCount)")
                    }
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(warningCount > 0 ? Color.yellow : Color.pitGrey)
                    if investigationCount > 0 {
                        Text("调查 \(investigationCount)").font(.caption2).foregroundStyle(Color.yellow)
                    }
                    if penaltyCount > 0 {
                        Text("处罚 \(penaltyCount)").font(.caption2).foregroundStyle(Color.redline)
                    }
                    if deletedLapCount > 0 {
                        Text("圈速取消 \(deletedLapCount)")
                            .font(.caption2).foregroundStyle(Color.orange)
                    }
                }
            }

            HStack(spacing: 10) {
                TyreBadge(compound: entry.stint?.compound)
                if let age = TimingFormat.tyreAge(entry: entry) {
                    Text("胎龄 \(age)")
                }
                if let lap = entry.lap {
                    Text("第 \(lap.lapNumber) 圈")
                    Text(TimingFormat.lap(lap.lapDuration))
                        .monospacedDigit().foregroundStyle(Color.timingWhite)
                }
                if entry.pitCount > 0 { Text("\(entry.pitCount) 停") }
                Spacer()
                Image(systemName: "chevron.right").font(.caption2)
            }
            .font(.caption).foregroundStyle(Color.pitGrey)
            .padding(.leading, 81)

            if let lap = entry.lap,
               lap.durationSector1 != nil || lap.durationSector2 != nil || lap.durationSector3 != nil {
                HStack(spacing: 0) {
                    SectorTime(label: "S1", value: lap.durationSector1)
                    SectorTime(label: "S2", value: lap.durationSector2)
                    SectorTime(label: "S3", value: lap.durationSector3)
                    Spacer()
                }
                .padding(.leading, 81)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 12)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("第 \(entry.position) 名，\(entry.driver.chineseName)，\(entry.driver.teamChineseName)，头车差距 \(TimingFormat.gap(entry.gapToLeader, position: entry.position))，前车差距 \(TimingFormat.intervalValue(entry.interval))，\(TimingFormat.compound(entry.stint?.compound))，旗帜警告 \(warningCount) 次，调查 \(investigationCount) 次，处罚 \(penaltyCount) 次，圈速取消 \(deletedLapCount) 次")
        .accessibilityHint("双击查看圈速、轮胎和进站详情")
    }
}

private struct SectorTime: View {
    let label: String
    let value: Double?

    var body: some View {
        HStack(spacing: 4) {
            Text(label).foregroundStyle(Color.pitGrey)
            Text(TimingFormat.sector(value)).foregroundStyle(Color.timingWhite)
        }
        .font(.caption2.monospacedDigit())
        .frame(width: 76, alignment: .leading)
    }
}

struct TyreBadge: View {
    let compound: String?

    var color: Color {
        switch compound?.uppercased() {
        case "SOFT": return .red
        case "MEDIUM": return .yellow
        case "HARD": return .white
        case "INTERMEDIATE": return .green
        case "WET": return .blue
        default: return .pitGrey
        }
    }

    var body: some View {
        Text(TimingFormat.compound(compound))
            .font(.caption2.weight(.bold)).foregroundStyle(color)
            .padding(.horizontal, 6).padding(.vertical, 3)
            .overlay(RoundedRectangle(cornerRadius: 4).stroke(color.opacity(0.65), lineWidth: 1))
    }
}

struct RaceControlList: View {
    let messages: [RaceControlMessage]
    let drivers: [OpenF1Driver]
    let sessions: [OpenF1Session]
    @AppStorage("raceControl.language") private var language = "zh"

    var body: some View {
        if messages.isEmpty {
            EmptyState(title: "暂无赛会消息", message: "这个比赛周暂无赛会记录，或上游尚未提供历史消息。")
        } else {
            LazyVStack(spacing: 0) {
                HStack(spacing: 10) {
                    Text("整周 \(messages.count) 条")
                    Spacer()
                    Picker("赛会消息语言", selection: $language) {
                        Text("中文").tag("zh")
                        Text("对照").tag("both")
                        Text("EN").tag("en")
                    }
                    .pickerStyle(.segmented)
                    .frame(width: 190)
                }
                .font(.caption).foregroundStyle(Color.pitGrey)
                .padding(.horizontal, 16).padding(.vertical, 10)
                if language != "en" {
                    Text("中文辅助翻译，英文原文为准")
                        .font(.caption2).foregroundStyle(Color.pitGrey)
                        .padding(.horizontal, 16).padding(.bottom, 6)
                }
                ForEach(messages) { item in
                    HStack(alignment: .top, spacing: 12) {
                        Text(item.date.formatted(date: .omitted, time: .shortened))
                            .font(.caption.monospacedDigit()).foregroundStyle(Color.pitGrey)
                            .frame(width: 58, alignment: .leading)
                        Rectangle().fill(flagColor(item.flag)).frame(width: 3)
                        VStack(alignment: .leading, spacing: 6) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(language == "en" ? item.category : item.chineseSummary)
                                    .font(.caption.weight(.bold)).foregroundStyle(flagColor(item.flag))
                                HStack(spacing: 8) {
                                    if let session = sessions.first(where: { $0.sessionKey == item.sessionKey }) {
                                        Text(session.localizedName).font(.caption2).foregroundStyle(Color.redline)
                                    }
                                    if let lap = item.lapNumber {
                                        Text("第 \(lap) 圈").font(.caption2).foregroundStyle(Color.pitGrey)
                                    }
                                }
                            }
                            if language == "en" {
                                Text(item.message).font(.subheadline).foregroundStyle(Color.timingWhite)
                                    .fixedSize(horizontal: false, vertical: true)
                            } else {
                                Text(item.chineseMessage).font(.subheadline).foregroundStyle(Color.timingWhite)
                                    .fixedSize(horizontal: false, vertical: true)
                                if language == "both" {
                                    Text(item.message).font(.caption).foregroundStyle(Color.pitGrey)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                            if let number = item.driverNumber,
                               let driver = drivers.first(where: { $0.driverNumber == number }) {
                                Text("#\(number) \(driver.chineseName) · \(driver.teamChineseName)").font(.caption).foregroundStyle(Color.pitGrey)
                            }
                        }
                    }
                    .padding(.horizontal, 16).padding(.vertical, 13)
                    Divider().overlay(Color.white.opacity(0.07))
                }
            }
            .background(Color.rubber.opacity(0.42))
        }
    }

    private func flagColor(_ flag: String?) -> Color {
        let value = flag?.uppercased() ?? ""
        if value.contains("RED") { return .red }
        if value.contains("YELLOW") || value.contains("BLACK") { return .yellow }
        if value.contains("GREEN") || value.contains("BLUE") { return .green }
        if value.contains("CHEQUERED") { return .white }
        return .pitGrey
    }
}

struct ErrorBanner: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "wifi.exclamationmark").foregroundStyle(.yellow)
            Text(message).font(.caption).foregroundStyle(Color.timingWhite)
            Spacer()
            Button("重试", action: retry).font(.caption.weight(.bold))
        }
        .padding(12).background(Color.yellow.opacity(0.09), in: RoundedRectangle(cornerRadius: 10))
    }
}

struct DataFooter: View {
    let lastUpdated: Date?
    let lastDataDate: Date?
    let isRefreshing: Bool
    let autoRefresh: Bool

    var body: some View {
        VStack(spacing: 6) {
            HStack(spacing: 7) {
                if isRefreshing { ProgressView().scaleEffect(0.65) }
                Image(systemName: autoRefresh ? "arrow.triangle.2.circlepath" : "pause.circle")
                Text(lastUpdated.map { "更新于 \($0.formatted(date: .omitted, time: .standard))" } ?? "等待首次更新")
                Text("· OpenF1")
            }
            if let lastDataDate {
                Text("数据时间 \(lastDataDate.formatted(date: .omitted, time: .standard)) · \(autoRefresh ? "自动刷新开启" : "自动刷新已暂停")")
            }
        }
        .font(.caption2).foregroundStyle(Color.pitGrey)
    }
}
