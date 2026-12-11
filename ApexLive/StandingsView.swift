import SwiftUI

struct StandingsView: View {
    @EnvironmentObject private var model: SeasonViewModel
    @State private var selection = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                LazyVStack(spacing: 14) {
                    Text(model.season.isEmpty ? "赛季排名" : "\(model.season) 排名")
                        .font(.title2.weight(.bold)).frame(maxWidth: .infinity, alignment: .center)
                    Picker("排名类型", selection: $selection) {
                        Text("车手").tag(0)
                        Text("车队").tag(1)
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal, 16)

                    if let error = model.errorMessage {
                        ErrorBanner(message: error) { Task { await model.load() } }
                            .padding(.horizontal, 16)
                    }

                    if model.isLoading && model.drivers.isEmpty {
                        ProgressView().tint(.redline).padding(50)
                    } else {
                        VStack(spacing: 0) {
                            HStack {
                                Text(selection == 0 ? "车手" : "车队")
                                Spacer()
                                Text("胜").frame(width: 48)
                                Text("积分").frame(width: 64)
                            }
                            .font(.subheadline).foregroundStyle(Color.pitGrey)
                            .padding(.horizontal, 18).padding(.vertical, 8)

                            if selection == 0 { driverList } else { constructorList }
                        }
                        .background(Color.rubber.opacity(0.52))
                        .clipShape(RoundedRectangle(cornerRadius: 26))
                        .padding(.horizontal, 12)
                    }

                    Text("官方图片已内置 · 赛季 \(model.season.isEmpty ? "—" : model.season)")
                        .font(.caption2).foregroundStyle(Color.pitGrey).padding(.vertical, 10)
                }
                .padding(.top, 6)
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
            LazyVStack(spacing: 0) {
                ForEach(model.drivers) { item in
                    DriverStandingRow(item: item)
                    Divider().overlay(Color.white.opacity(0.07)).padding(.leading, 102)
                }
            }
        }
    }

    @ViewBuilder
    private var constructorList: some View {
        if model.constructors.isEmpty {
            EmptyState(title: "暂无车队积分", message: "赛季开始后会自动更新。", action: { Task { await model.load() } })
        } else {
            LazyVStack(spacing: 0) {
                ForEach(model.constructors) { item in
                    ConstructorStandingRow(item: item, drivers: drivers(for: item.Constructor))
                    Divider().overlay(Color.white.opacity(0.07)).padding(.leading, 102)
                }
            }
        }
    }

    private func drivers(for constructor: Constructor) -> String {
        model.drivers.filter { item in
            item.Constructors.contains {
                MediaCatalog.teamKey($0.name) == MediaCatalog.teamKey(constructor.name)
            }
        }
        .map { $0.Driver.chineseName }
        .joined(separator: "、")
    }
}

private struct DriverStandingRow: View {
    let item: DriverStanding

    var body: some View {
        HStack(spacing: 10) {
            StandingPosition(value: item.position)
            DriverPhotoView(
                urlString: nil, code: item.Driver.code ?? "",
                teamName: item.Constructors.first?.name ?? "", size: 54,
                nationality: item.Driver.nationality
            )
            VStack(alignment: .leading, spacing: 4) {
                Text(item.Driver.chineseName).font(.headline).foregroundStyle(Color.timingWhite).lineLimit(1).minimumScaleFactor(0.75)
                Text(item.Constructors.first?.chineseName ?? "—")
                    .font(.subheadline).foregroundStyle(Color.pitGrey).lineLimit(1).minimumScaleFactor(0.75)
            }
            Spacer(minLength: 3)
            StandingStats(wins: item.wins, points: item.points)
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
    }
}

private struct ConstructorStandingRow: View {
    let item: ConstructorStanding
    let drivers: String

    var body: some View {
        HStack(spacing: 10) {
            StandingPosition(value: item.position)
            TeamLogoView(teamName: item.Constructor.name, size: 54)
            VStack(alignment: .leading, spacing: 4) {
                Text(item.Constructor.chineseName).font(.headline).foregroundStyle(Color.timingWhite).lineLimit(1).minimumScaleFactor(0.75)
                Text(drivers).font(.caption).foregroundStyle(Color.pitGrey).lineLimit(1).minimumScaleFactor(0.75)
            }
            Spacer(minLength: 3)
            StandingStats(wins: item.wins, points: item.points)
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
    }
}

private struct StandingStats: View {
    let wins: String
    let points: String

    var body: some View {
        HStack(spacing: 0) {
            Text(wins).frame(width: 48)
            Text(points).frame(width: 64)
        }
        .font(.title3).monospacedDigit().foregroundStyle(Color.timingWhite)
    }
}

private struct StandingPosition: View {
    let value: String

    var body: some View {
        Text(value).font(.system(size: 22, weight: .regular, design: .rounded))
            .monospacedDigit().foregroundStyle((Int(value) ?? 99) <= 3 ? Color.timingWhite : Color.pitGrey)
            .frame(width: 28)
    }
}
