import SwiftUI

struct DriverDetailView: View {
    let entry: LeaderboardEntry
    let sessionName: String
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var model: LiveViewModel

    private var warnings: DriverWarningSummary {
        model.warningSummaries[entry.driver.driverNumber] ?? DriverWarningSummary()
    }
    private var weekendWarnings: DriverWarningSummary {
        model.weekendWarningSummaries[entry.driver.driverNumber] ?? DriverWarningSummary()
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 22) {
                    HStack(spacing: 16) {
                        DriverPortrait(driver: entry.driver)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(entry.driver.chineseName).font(.title3.weight(.bold))
                            Text(entry.driver.displayName).font(.caption).foregroundStyle(Color.pitGrey)
                            Text(entry.driver.teamChineseName).font(.subheadline.weight(.semibold))
                            Text("#\(entry.driver.driverNumber) · \(entry.driver.nameAcronym)")
                                .font(.subheadline.monospacedDigit()).foregroundStyle(Color(hex: entry.teamColor))
                        }
                        Spacer(minLength: 0)
                    }

                    HStack(spacing: 12) {
                        MetricBlock(title: "当前名次", value: entry.position == 999 ? "—" : "P\(entry.position)", accent: .redline)
                        MetricBlock(title: "与领跑者", value: TimingFormat.gap(entry.gapToLeader, position: entry.position), accent: .timingWhite)
                    }

                    VStack(spacing: 0) {
                        DetailLine(title: "上一圈", value: TimingFormat.lap(entry.lap?.lapDuration))
                        DetailLine(title: "与前车差距", value: TimingFormat.intervalValue(entry.interval))
                        DetailLine(title: "圈数", value: entry.lap.map { "第 \($0.lapNumber) 圈" } ?? "—")
                        DetailLine(title: "S1 第一段", value: TimingFormat.sector(entry.lap?.durationSector1))
                        DetailLine(title: "S2 第二段", value: TimingFormat.sector(entry.lap?.durationSector2))
                        DetailLine(title: "S3 第三段", value: TimingFormat.sector(entry.lap?.durationSector3))
                        DetailLine(title: "本圈尾速", value: entry.lap?.stSpeed.map { "\($0) km/h" } ?? "—")
                    }
                    .background(Color.rubber, in: RoundedRectangle(cornerRadius: 14))

                    VStack(spacing: 0) {
                        DetailLine(title: "当前场次旗帜警告", value: "\(warnings.warningTotal) 次")
                        DetailLine(title: "赛道限制黑白旗", value: "\(warnings.trackLimits)")
                        DetailLine(title: "本场圈速取消（不计警告）", value: "\(warnings.deletedLaps)")
                        DetailLine(title: "其他黑白旗／蓝旗", value: "\(warnings.flags)")
                        DetailLine(title: "调查／记录", value: "\(warnings.investigations)")
                        DetailLine(title: "赛会处罚", value: "\(warnings.penalties)")
                        DetailLine(title: "整周旗帜警告", value: "\(weekendWarnings.warningTotal) 次")
                        DetailLine(title: "整周圈速取消", value: "\(weekendWarnings.deletedLaps)")
                    }
                    .background(Color.rubber, in: RoundedRectangle(cornerRadius: 14))

                    VStack(spacing: 0) {
                        DetailLine(title: "轮胎", value: TimingFormat.compound(entry.stint?.compound))
                        DetailLine(title: "估算胎龄", value: TimingFormat.tyreAge(entry: entry).map { "\($0) 圈" } ?? "—")
                        DetailLine(title: "当前 stint", value: entry.stint.map { "第 \($0.stintNumber) 段" } ?? "—")
                        DetailLine(title: "进站次数", value: "\(entry.pitCount)")
                        DetailLine(title: "较初始排名", value: entry.positionChange.map { $0 > 0 ? "上升 \($0) 位" : $0 < 0 ? "下降 \(abs($0)) 位" : "不变" } ?? "—")
                    }
                    .background(Color.rubber, in: RoundedRectangle(cornerRadius: 14))

                    Text("数据来自 OpenF1。S1／S2／S3 为最近完成圈的分段成绩；胎龄按当前圈数与 stint 估算，练习赛或数据中断时部分字段可能为空。")
                        .font(.caption).foregroundStyle(Color.pitGrey)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(20)
            }
            .background(Color.carbon.ignoresSafeArea())
            .navigationTitle(sessionName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        model.toggleFavorite(entry.driver.driverNumber)
                    } label: {
                        Image(systemName: model.isFavorite(entry.driver.driverNumber) ? "star.fill" : "star")
                            .foregroundStyle(model.isFavorite(entry.driver.driverNumber) ? Color.redline : Color.timingWhite)
                    }
                    .accessibilityLabel(model.isFavorite(entry.driver.driverNumber) ? "取消关注" : "关注车手")
                    Button("完成") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }
}

struct MetricBlock: View {
    let title: String
    let value: String
    let accent: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title).font(.caption).foregroundStyle(Color.pitGrey)
            Text(value).font(.system(size: 28, weight: .black, design: .rounded))
                .monospacedDigit().foregroundStyle(accent).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16).background(Color.rubber, in: RoundedRectangle(cornerRadius: 14))
    }
}

struct DetailLine: View {
    let title: String
    let value: String

    var body: some View {
        HStack {
            Text(title).foregroundStyle(Color.pitGrey)
            Spacer()
            Text(value).monospacedDigit().foregroundStyle(Color.timingWhite)
        }
        .font(.subheadline).padding(14)
        .overlay(alignment: .bottom) { Divider().overlay(Color.white.opacity(0.06)).padding(.leading, 14) }
    }
}
