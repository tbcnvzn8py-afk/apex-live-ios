import SwiftUI

struct StandingsView: View {
    @EnvironmentObject private var model: SeasonViewModel
    @EnvironmentObject private var liveModel: LiveViewModel
    @State private var selection = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    Picker("积分类型", selection: $selection) {
                        Text("车手积分").tag(0)
                        Text("车队积分").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16).padding(.top, 10)

                    if let error = model.errorMessage {
                        ErrorBanner(message: error) { Task { await model.load() } }
                            .padding(.horizontal, 16)
                    }

                    if model.isLoading && model.drivers.isEmpty {
                        ProgressView().tint(.redline).padding(50)
                    } else if selection == 0 {
                        driverList
                    } else {
                        constructorList
                    }

                    Text("赛季 \(model.season.isEmpty ? "—" : model.season) · Jolpica")
                        .font(.caption2).foregroundStyle(Color.pitGrey).padding(.vertical, 12)
                }
            }
            .background(Color.carbon.ignoresSafeArea())
            .navigationTitle("积分榜")
            .toolbarBackground(Color.carbon, for: .navigationBar)
            .refreshable { await model.load() }
            .task { model.loadIfNeeded() }
        }
    }

    @ViewBuilder
    private var driverList: some View {
        if model.drivers.isEmpty {
            EmptyState(title: "暂无车手积分", message: "赛季开始后会自动更新。", action: { Task { await model.load() } })
        } else {
            let leader = Double(model.drivers.first?.points ?? "0") ?? 0
            LazyVStack(spacing: 0) {
                ForEach(model.drivers) { item in
                    HStack(spacing: 12) {
                        StandingPosition(value: item.position)
                        let teamName = item.Constructors.first?.name ?? ""
                        DriverPhotoView(
                            urlString: liveModel.rows.first(where: { $0.driver.nameAcronym == item.Driver.code })?.driver.headshotURL,
                            code: item.Driver.code ?? "—", teamName: teamName, size: 42
                        )
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.Driver.chineseName).font(.headline).foregroundStyle(Color.timingWhite)
                            HStack(spacing: 6) {
                                if let code = item.Driver.code { Text(code).font(.caption.weight(.bold)).foregroundStyle(Color.redline) }
                                if let number = item.Driver.permanentNumber { Text("#\(number)") }
                                Text(item.Constructors.first?.chineseName ?? "—")
                            }
                            .font(.caption).foregroundStyle(Color.pitGrey)
                        }
                        Spacer()
                        PointsView(points: item.points, wins: item.wins, leader: leader)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 13)
                    Divider().overlay(Color.white.opacity(0.07)).padding(.leading, 60)
                }
            }
            .background(Color.rubber.opacity(0.42))
        }
    }

    @ViewBuilder
    private var constructorList: some View {
        if model.constructors.isEmpty {
            EmptyState(title: "暂无车队积分", message: "赛季开始后会自动更新。", action: { Task { await model.load() } })
        } else {
            let leader = Double(model.constructors.first?.points ?? "0") ?? 0
            LazyVStack(spacing: 0) {
                ForEach(model.constructors) { item in
                    HStack(spacing: 12) {
                        StandingPosition(value: item.position)
                        TeamLogoView(teamName: item.Constructor.name, size: 42)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(item.Constructor.chineseName).font(.headline).foregroundStyle(Color.timingWhite)
                            Text(item.Constructor.nationality).font(.caption).foregroundStyle(Color.pitGrey)
                        }
                        Spacer()
                        PointsView(points: item.points, wins: item.wins, leader: leader)
                    }
                    .padding(.horizontal, 16).padding(.vertical, 14)
                    Divider().overlay(Color.white.opacity(0.07)).padding(.leading, 60)
                }
            }
            .background(Color.rubber.opacity(0.42))
        }
    }
}

struct StandingPosition: View {
    let value: String
    var body: some View {
        Text(value).font(.system(size: 24, weight: .black, design: .rounded))
            .monospacedDigit().foregroundStyle((Int(value) ?? 99) <= 3 ? Color.timingWhite : Color.pitGrey)
            .frame(width: 32)
    }
}

struct PointsView: View {
    let points: String
    let wins: String
    let leader: Double

    var body: some View {
        let numeric = Double(points) ?? 0
        VStack(alignment: .trailing, spacing: 3) {
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(points).font(.system(.title3, design: .rounded).weight(.black)).monospacedDigit()
                Text("分").font(.caption2).foregroundStyle(Color.pitGrey)
            }
            Text("\(wins) 胜" + (numeric < leader ? " · 落后 \(Int(leader - numeric))" : ""))
                .font(.caption2).foregroundStyle(Color.pitGrey)
        }
    }
}
