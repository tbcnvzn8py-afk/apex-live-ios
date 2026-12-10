import Foundation
import ActivityKit

@available(iOS 16.1, *)
struct ApexLiveActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var sessionName: String
        var circuitName: String
        var isLive: Bool
        var updatedAt: Date
        var drivers: [ActivityDriver]
    }

    struct ActivityDriver: Codable, Hashable, Identifiable {
        var id: Int { position }
        var position: Int
        var code: String
        var chineseName: String
        var gap: String
        var teamColor: String
        var tyre: String
    }

    var sessionID: String
}
