import ActivityKit
import WidgetKit
import SwiftUI

@available(iOS 16.1, *)
struct ApexLiveActivityWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ApexLiveActivityAttributes.self) { context in
            LockScreenActivityView(state: context.state)
                .activityBackgroundTint(Color(red: 0.031, green: 0.035, blue: 0.043))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(context.state.sessionName).font(.headline)
                        Text(context.state.circuitName).font(.caption2).lineLimit(1)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Label(context.state.isLive ? "直播" : "已结束", systemImage: "circle.fill")
                        .font(.caption).foregroundStyle(context.state.isLive ? .red : .secondary)
                }
                DynamicIslandExpandedRegion(.center) {
                    if let leader = context.state.drivers.first {
                        HStack {
                            Text("P1").font(.title3.weight(.black))
                            Text(leader.code).font(.title2.weight(.black))
                            Text(leader.chineseName).font(.caption).lineLimit(1)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 12) {
                        ForEach(context.state.drivers.dropFirst().prefix(3)) { driver in
                            HStack(spacing: 4) {
                                Text("\(driver.position)").font(.caption2)
                                Text(driver.code).font(.caption.weight(.bold))
                                Text(driver.gap).font(.caption2.monospacedDigit())
                            }
                        }
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Circle().fill(context.state.isLive ? Color.red : Color.gray).frame(width: 6, height: 6)
                    Text("P1 \(context.state.drivers.first?.code ?? "—")").font(.caption2.weight(.bold))
                }
            } compactTrailing: {
                Text(context.state.drivers.dropFirst().first?.gap ?? context.state.sessionName)
                    .font(.caption2.monospacedDigit()).lineLimit(1)
            } minimal: {
                Text(context.state.drivers.first?.code ?? "F1").font(.caption2.weight(.black))
            }
            .keylineTint(Color(red: 1.0, green: 0.188, blue: 0.290))
        }
    }
}

@available(iOS 16.1, *)
private struct LockScreenActivityView: View {
    let state: ApexLiveActivityAttributes.ContentState

    var body: some View {
        VStack(spacing: 9) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(state.sessionName).font(.headline)
                    Text(state.circuitName).font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Label(state.isLive ? "直播中" : "已结束", systemImage: "circle.fill")
                    .font(.caption.weight(.bold)).foregroundStyle(state.isLive ? .red : .secondary)
            }

            ForEach(state.drivers) { driver in
                HStack(spacing: 9) {
                    Text("\(driver.position)").font(.system(size: 17, weight: .black, design: .rounded))
                        .frame(width: 20)
                    RoundedRectangle(cornerRadius: 1).fill(Color(activityHex: driver.teamColor))
                        .frame(width: 3, height: 22)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(driver.code).font(.subheadline.weight(.heavy))
                        Text(driver.chineseName).font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                    }
                    Spacer()
                    Text(driver.tyre).font(.caption2).foregroundStyle(.secondary)
                    Text(driver.gap).font(.subheadline.monospacedDigit().weight(.semibold))
                        .frame(minWidth: 66, alignment: .trailing)
                }
            }

            HStack {
                Text("Apex Live · 前五名")
                Spacer()
                Text("更新 \(state.updatedAt.formatted(date: .omitted, time: .shortened))")
            }
            .font(.caption2).foregroundStyle(.secondary)
        }
        .padding(14)
        .foregroundStyle(.white)
    }
}

@available(iOS 16.1, *)
@main
struct ApexLiveActivityBundle: WidgetBundle {
    var body: some Widget { ApexLiveActivityWidget() }
}

private extension Color {
    init(activityHex: String) {
        let value = UInt64(activityHex, radix: 16) ?? 0x8B929E
        self.init(
            red: Double((value >> 16) & 0xFF) / 255,
            green: Double((value >> 8) & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
