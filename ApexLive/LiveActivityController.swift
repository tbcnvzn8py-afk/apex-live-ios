import Foundation
import ActivityKit

@available(iOS 16.1, *)
enum LiveActivitySnapshot {
    static func make(session: OpenF1Session, rows: [LeaderboardEntry]) -> ApexLiveActivityAttributes.ContentState {
        let drivers = rows.filter { $0.position != 999 }.prefix(5).map { entry in
            ApexLiveActivityAttributes.ActivityDriver(
                position: entry.position,
                code: entry.driver.nameAcronym,
                chineseName: entry.driver.chineseName,
                gap: TimingFormat.gap(entry.gapToLeader, position: entry.position),
                teamColor: entry.driver.teamColour,
                tyre: TimingFormat.compound(entry.stint?.compound)
            )
        }
        return ApexLiveActivityAttributes.ContentState(
            sessionName: session.localizedName,
            circuitName: session.circuitChineseName,
            isLive: session.isLive(), updatedAt: Date(), drivers: Array(drivers)
        )
    }
}

@available(iOS 16.1, *)
@MainActor
enum LiveActivityController {
    private static var activity: Activity<ApexLiveActivityAttributes>?

    static func sync(session: OpenF1Session, rows: [LeaderboardEntry]) async -> String {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            return "系统未允许实时活动，请在 iOS 设置中开启。"
        }
        let state = LiveActivitySnapshot.make(session: session, rows: rows)
        guard !state.drivers.isEmpty else {
            await stop()
            return "暂无有效排名，已结束旧的实时活动。"
        }
        do {
            let sessionID = String(session.sessionKey)
            let existing = activity ?? Activity<ApexLiveActivityAttributes>.activities.first(where: {
                $0.attributes.sessionID == sessionID
            })
            if existing == nil || existing?.attributes.sessionID != sessionID {
                await stop()
                let attributes = ApexLiveActivityAttributes(sessionID: sessionID)
                activity = try Activity.request(attributes: attributes, contentState: state, pushType: nil)
                return state.isLive ? "锁屏与灵动岛实时活动已开启。" : "已显示最近一场，状态为已结束。"
            }
            activity = existing
            await activity?.update(using: state)
            return "实时活动已更新。"
        } catch {
            return "实时活动操作失败：\(error.localizedDescription)"
        }
    }

    static func stop() async {
        for existing in Activity<ApexLiveActivityAttributes>.activities {
            await existing.end(using: nil, dismissalPolicy: .immediate)
        }
        activity = nil
    }
}
