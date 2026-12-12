import SwiftUI

struct TrackPositionView: View {
    let session: OpenF1Session
    let rows: [LeaderboardEntry]
    @StateObject private var model = TrackPositionViewModel()

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("赛道实时位置").font(.headline)
                    Text(session.isLive() ? "公开坐标直播 · 每 5 秒更新" : "已结束 · 最后记录位置")
                        .font(.caption).foregroundStyle(Color.pitGrey)
                }
                Spacer()
                StatusPill(text: session.isLive() ? "LIVE" : "已结束", isLive: session.isLive())
            }
            .padding(.horizontal, 16)

            ZStack {
                TrackPositionCanvas(outline: model.outline, locations: model.locations, rows: rows)
                    .frame(height: 320)
                    .background(Color.rubber.opacity(0.72), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                if model.isLoading && model.locations.isEmpty {
                    ProgressView().tint(.redline)
                }
            }
            .padding(.horizontal, 16)

            if let error = model.errorMessage {
                Text(error).font(.caption).foregroundStyle(Color.pitGrey)
                    .padding(.horizontal, 16).frame(maxWidth: .infinity, alignment: .leading)
            }
            HStack {
                Text("已显示 \(model.locations.count) 台车")
                Spacer()
                if let date = model.lastUpdated {
                    Text("坐标 \(date.formatted(date: .omitted, time: .standard))")
                }
            }
            .font(.caption2).foregroundStyle(Color.pitGrey).padding(.horizontal, 16)
            Text("位置由 OpenF1 公开坐标绘制；赛道轮廓来自单圈轨迹，非官方地图比例。维修区车辆可能位于轮廓之外。")
                .font(.caption2).foregroundStyle(Color.pitGrey)
                .padding(.horizontal, 16).frame(maxWidth: .infinity, alignment: .leading)
        }
        .onAppear { model.start(session: session, rows: rows) }
        .onDisappear { model.stop() }
        .onChange(of: session.sessionKey) { _ in model.start(session: session, rows: rows) }
    }
}

private struct TrackPositionCanvas: View {
    let outline: [LocationUpdate]
    let locations: [LocationUpdate]
    let rows: [LeaderboardEntry]

    var body: some View {
        Canvas { context, size in
            let transform = TrackMapTransform(outline: outline, locations: locations, size: size)
            if outline.count > 5 {
                var path = Path()
                for (index, point) in outline.enumerated() {
                    let value = transform.point(point)
                    if index == 0 { path.move(to: value) } else { path.addLine(to: value) }
                }
                path.closeSubpath()
                context.stroke(path, with: .color(.black.opacity(0.28)), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
                context.stroke(path, with: .color(.white.opacity(0.48)), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                let start = transform.point(outline[0])
                context.fill(Path(ellipseIn: CGRect(x: start.x - 3, y: start.y - 3, width: 6, height: 6)), with: .color(.white))
            }
            for location in locations {
                guard let row = rows.first(where: { $0.driver.driverNumber == location.driverNumber }) else { continue }
                let point = transform.point(location)
                let color = TeamColors.color(for: row.driver.teamName)
                let circle = Path(ellipseIn: CGRect(x: point.x - 6, y: point.y - 6, width: 12, height: 12))
                context.fill(circle, with: .color(color))
                context.stroke(circle, with: .color(.white.opacity(0.9)), lineWidth: 1)
                context.draw(
                    Text(row.driver.nameAcronym).font(.system(size: 8, weight: .bold)).foregroundColor(.white),
                    at: CGPoint(x: point.x, y: point.y - 13), anchor: .center
                )
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
        .accessibilityLabel("赛道位置图，显示 \(locations.count) 台车的公开坐标")
    }
}

private struct TrackMapTransform {
    let minX: Double
    let maxY: Double
    let scale: CGFloat
    let offsetX: CGFloat
    let offsetY: CGFloat

    init(outline: [LocationUpdate], locations: [LocationUpdate], size: CGSize) {
        let source = outline.count > 5 ? outline : locations
        let xs = source.map(\.x)
        let ys = source.map(\.y)
        let minX = xs.min() ?? 0
        let maxX = xs.max() ?? 1
        let minY = ys.min() ?? 0
        let maxY = ys.max() ?? 1
        let padding: CGFloat = 28
        let scale = min((size.width - padding * 2) / CGFloat(max(1, maxX - minX)), (size.height - padding * 2) / CGFloat(max(1, maxY - minY)))
        let usedWidth = CGFloat(maxX - minX) * scale
        let usedHeight = CGFloat(maxY - minY) * scale
        self.minX = minX
        self.maxY = maxY
        self.scale = scale
        self.offsetX = (size.width - usedWidth) / 2
        self.offsetY = (size.height - usedHeight) / 2
    }

    func point(_ location: LocationUpdate) -> CGPoint {
        CGPoint(x: offsetX + CGFloat(location.x - minX) * scale, y: offsetY + CGFloat(maxY - location.y) * scale)
    }
}
