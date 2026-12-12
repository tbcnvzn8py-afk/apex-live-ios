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
                    HStack(alignment: .top, spacing: 7) {
                        Image(systemName: "flag.checkered")
                            .font(.caption.weight(.bold)).foregroundStyle(.red)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(context.state.circuitName)
                                .font(.caption.weight(.semibold)).lineLimit(1)
                            Text(context.state.sessionName)
                                .font(.caption2).foregroundStyle(.secondary).lineLimit(1)
                        }
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ActivityStatusPill(isLive: context.state.isLive)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack(spacing: 8) {
                        ForEach(context.state.drivers.prefix(3)) { driver in
                            IslandDriverCard(driver: driver)
                        }
                    }
                    .padding(.top, 7)
                }
            } compactLeading: {
                HStack(spacing: 4) {
                    Circle().fill(context.state.isLive ? Color.red : Color.gray)
                        .frame(width: 5, height: 5)
                    Text("P1 \(context.state.drivers.first?.code ?? "—")")
                        .font(.caption2.weight(.bold)).lineLimit(1)
                }
            } compactTrailing: {
                if let second = context.state.drivers.dropFirst().first {
                    Text("P2 \(second.gap)")
                        .font(.caption2.monospacedDigit()).lineLimit(1)
                } else {
                    Text(context.state.isLive ? "LIVE" : "END")
                        .font(.caption2.weight(.semibold))
                }
            } minimal: {
                Text(context.state.drivers.first?.code ?? "F1")
                    .font(.caption2.weight(.black)).lineLimit(1)
            }
            .keylineTint(Color(red: 1.0, green: 0.188, blue: 0.290))
        }
    }
}

@available(iOS 16.1, *)
private struct LockScreenActivityView: View {
    let state: ApexLiveActivityAttributes.ContentState

    var body: some View {
        VStack(spacing: 8) {
            VStack(spacing: 5) {
                HStack(spacing: 7) {
                    Capsule().fill(Color.red).frame(width: 18, height: 3)
                    Text("APEX LIVE")
                        .font(.system(size: 9, weight: .heavy)).tracking(1.1)
                    Text("· \(state.sessionName)")
                        .font(.system(size: 10)).foregroundStyle(.secondary)
                    Spacer(minLength: 4)
                    ActivityStatusPill(isLive: state.isLive)
                }
                HStack {
                    Text(state.circuitName)
                        .font(.system(size: 14, weight: .semibold)).lineLimit(1)
                    Spacer()
                    Text("更新 \(state.updatedAt.formatted(date: .omitted, time: .shortened))")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.secondary)
                }
            }

            VStack(spacing: 0) {
                ForEach(Array(state.drivers.prefix(3).enumerated()), id: \.element.id) { index, driver in
                    LockScreenDriverRow(driver: driver)
                    if index < 2 {
                        Divider().overlay(Color.white.opacity(0.07)).padding(.leading, 28)
                    }
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .foregroundStyle(.white)
    }
}

@available(iOS 16.1, *)
private struct LockScreenDriverRow: View {
    let driver: ApexLiveActivityAttributes.ActivityDriver

    var body: some View {
        HStack(spacing: 8) {
            Text("P\(driver.position)")
                .font(.system(size: 11, weight: .bold, design: .rounded))
                .foregroundStyle(.secondary)
                .frame(width: 22, alignment: .leading)
            Circle().fill(Color(activityHex: driver.teamColor)).frame(width: 6, height: 6)
            Text(driver.code)
                .font(.system(size: 16, weight: .heavy, design: .rounded))
                .frame(width: 42, alignment: .leading)
            Text(driver.chineseName)
                .font(.system(size: 11)).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.75)
            Spacer(minLength: 2)
            Text(driver.tyre)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 6).padding(.vertical, 3)
                .background(
                    Color.white.opacity(0.06),
                    in: RoundedRectangle(cornerRadius: 6, style: .continuous)
                )
            Text(driver.gap)
                .font(.system(size: 13, weight: .semibold, design: .monospaced))
                .frame(width: 62, alignment: .trailing)
                .lineLimit(1).minimumScaleFactor(0.8)
        }
        .frame(height: 27)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("第 \(driver.position) 名，\(driver.chineseName)，\(driver.gap)，\(driver.tyre)")
    }
}

@available(iOS 16.1, *)
private struct IslandDriverCard: View {
    let driver: ApexLiveActivityAttributes.ActivityDriver

    var body: some View {
        VStack(spacing: 2) {
            Text("P\(driver.position)")
                .font(.caption2).foregroundStyle(.secondary)
            Text(driver.code)
                .font(.headline.weight(.heavy)).lineLimit(1)
            Text(driver.gap)
                .font(.caption2.monospacedDigit()).foregroundStyle(.secondary)
                .lineLimit(1).minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 7)
        .background(
            Color.white.opacity(0.065),
            in: RoundedRectangle(cornerRadius: 12, style: .continuous)
        )
    }
}

@available(iOS 16.1, *)
private struct ActivityStatusPill: View {
    let isLive: Bool

    var body: some View {
        HStack(spacing: 4) {
            Circle().fill(isLive ? Color.red : Color.gray).frame(width: 4, height: 4)
            Text(isLive ? "直播中" : "已结束")
                .font(.system(size: 10, weight: .semibold))
        }
        .foregroundStyle(isLive ? Color.red : Color.secondary)
        .padding(.horizontal, 7).padding(.vertical, 3)
        .background((isLive ? Color.red : Color.gray).opacity(0.14), in: Capsule())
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
