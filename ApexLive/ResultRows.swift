import SwiftUI

struct RaceResultsList: View {
    let results: [RaceResult]
    let emptyText: String

    var body: some View {
        if results.isEmpty {
            EmptyState(title: "暂无比赛结果", message: emptyText)
        } else {
            LazyVStack(spacing: 0) {
                ForEach(results) { result in
                    RaceResultRow(result: result)
                    Divider().overlay(Color.white.opacity(0.07)).padding(.leading, 88)
                }
            }
            .background(Color.rubber.opacity(0.48))
        }
    }
}

private struct RaceResultRow: View {
    let result: RaceResult

    var body: some View {
        HStack(spacing: 9) {
            ResultPosition(value: result.displayPosition)
            DriverPhotoView(
                urlString: nil, code: result.Driver.code ?? "", teamName: result.Constructor.name,
                size: 42, nationality: result.Driver.nationality
            )
            VStack(alignment: .leading, spacing: 3) {
                Text(result.Driver.chineseName).font(.subheadline.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                Text("发车 P\(result.grid ?? "—") · \(result.Constructor.chineseName)")
                    .font(.caption2).foregroundStyle(Color.pitGrey).lineLimit(1).minimumScaleFactor(0.8)
                if result.FastestLap?.rank == "1", let lap = result.FastestLap?.Time?.time {
                    Text("最快圈 \(lap)").font(.caption2).foregroundStyle(.purple)
                }
            }
            Spacer(minLength: 3)
            VStack(alignment: .trailing, spacing: 4) {
                Text(result.resultText).font(.subheadline.monospacedDigit().weight(.semibold))
                    .foregroundStyle(result.Time == nil ? Color.pitGrey : Color.timingWhite)
                Text("+\(result.points) 分 · \(result.laps ?? "—") 圈")
                    .font(.caption2).foregroundStyle(Color.pitGrey)
            }
        }
        .padding(.horizontal, 14).padding(.vertical, 11)
    }
}

struct QualifyingResultsList: View {
    let results: [QualifyingResult]

    var body: some View {
        if results.isEmpty {
            EmptyState(title: "暂无排位结果", message: "排位赛结束后会显示 Q1、Q2 和 Q3 成绩。")
        } else {
            VStack(spacing: 0) {
                HStack {
                    Text("车手").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Q1").frame(width: 61)
                    Text("Q2").frame(width: 61)
                    Text("Q3").frame(width: 61)
                }
                .font(.caption).foregroundStyle(Color.pitGrey)
                .padding(.horizontal, 14).padding(.vertical, 8)
                LazyVStack(spacing: 0) {
                    ForEach(results) { result in
                        QualifyingResultRow(result: result)
                        Divider().overlay(Color.white.opacity(0.07))
                    }
                }
            }
            .background(Color.rubber.opacity(0.48))
        }
    }
}

private struct QualifyingResultRow: View {
    let result: QualifyingResult

    var body: some View {
        HStack(spacing: 6) {
            ResultPosition(value: result.position)
            DriverPhotoView(
                urlString: nil, code: result.Driver.code ?? "", teamName: result.Constructor.name,
                size: 34, nationality: nil
            )
            Text(result.Driver.chineseName).font(.caption.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(result.Q1 ?? "—").frame(width: 61)
            Text(result.Q2 ?? "—").frame(width: 61)
            Text(result.Q3 ?? "—").frame(width: 61)
                .foregroundStyle(result.Q3 == nil ? Color.pitGrey : Color.timingWhite)
        }
        .font(.caption2.monospacedDigit())
        .padding(.horizontal, 12).padding(.vertical, 9)
    }
}

private struct ResultPosition: View {
    let value: String

    var body: some View {
        Text(value).font(.system(size: 21, weight: .bold, design: .rounded))
            .monospacedDigit().frame(width: 26)
            .foregroundStyle((Int(value) ?? 99) <= 3 ? Color.timingWhite : Color.pitGrey)
    }
}
