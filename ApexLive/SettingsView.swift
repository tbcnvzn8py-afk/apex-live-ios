import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var model: LiveViewModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("直播更新") {
                    Toggle("自动刷新", isOn: $model.autoRefresh)
                    Picker("比赛期间刷新", selection: $model.liveRefreshInterval) {
                        Text("每 5 秒 · 更及时").tag(5)
                        Text("每 10 秒 · 推荐").tag(10)
                        Text("每 20 秒 · 省电").tag(20)
                    }
                    LabeledContent("非比赛期间", value: "每 5 分钟")
                    LabeledContent("已关注车手", value: "\(model.favoriteNumbers.count)")
                    LabeledContent("当前时区", value: TimeZone.current.identifier)
                    Button {
                        Task { await model.refresh() }
                    } label: {
                        Label("立即刷新", systemImage: "arrow.clockwise")
                    }
                }

                Section("离线数据") {
                    Text("每次成功更新后自动保存最近场次。断网时仍可查看排名、圈速和赛会消息。")
                        .font(.caption).foregroundStyle(Color.pitGrey)
                    Button("清除离线缓存", role: .destructive) {
                        model.clearOfflineCache()
                    }
                }

                Section("观看比赛") {
                    Link(destination: URL(string: "https://www.formula1.com/")!) {
                        Label("打开 Formula 1 官方观看渠道", systemImage: "play.rectangle")
                    }
                    Text("Apex Live 提供实时计时、排名与赛事信息，不内嵌或转播比赛视频。")
                        .font(.caption).foregroundStyle(Color.pitGrey)
                }

                Section("数据来源") {
                    Link(destination: URL(string: "https://openf1.org/")!) {
                        LabeledContent("OpenF1", value: "实时计时")
                    }
                    Link(destination: URL(string: "https://api.jolpi.ca/")!) {
                        LabeledContent("Jolpica", value: "赛程与积分")
                    }
                    Text("非 Formula 1 官方产品。接口延迟、维修区或退赛状态可能导致部分字段为空；非比赛时间显示最近一场数据，并明确标记已结束。")
                        .font(.caption).foregroundStyle(Color.pitGrey)
                }

                Section("应用") {
                    LabeledContent("名称", value: "Apex Live")
                    LabeledContent("版本", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0.0")
                    LabeledContent("最低系统", value: "iOS 16")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.carbon)
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarTrailing) { Button("完成") { dismiss() } } }
        }
        .presentationDetents([.medium, .large])
    }
}
