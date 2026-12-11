import Foundation

enum TimingEngine {
    static func build(
        drivers: [OpenF1Driver],
        positions: [PositionUpdate],
        intervals: [IntervalUpdate],
        laps: [LapUpdate],
        stints: [Stint]
    ) -> [LeaderboardEntry] {
        let latestPositions = newest(positions, by: \.date)
        let initialPositions = Dictionary(grouping: positions, by: \.driverNumber)
            .compactMapValues { $0.min(by: { $0.date < $1.date })?.position }
        let latestIntervals = newest(intervals, by: \.date)
        let latestLaps = newest(laps) { $0.dateStart ?? .distantPast }
        let latestStints = Dictionary(grouping: stints, by: \.driverNumber)
            .compactMapValues { $0.max(by: { $0.stintNumber < $1.stintNumber }) }
        let stintCounts = Dictionary(grouping: stints, by: \.driverNumber).mapValues(\.count)

        return drivers.map { driver in
            let number = driver.driverNumber
            let latest = latestPositions[number]?.position
            let change = latest.flatMap { current in
                initialPositions[number].map { $0 - current }
            }
            return LeaderboardEntry(
                position: latest ?? 999,
                positionChange: change,
                driver: driver,
                gapToLeader: latestIntervals[number]?.gapToLeader,
                interval: latestIntervals[number]?.interval,
                lap: latestLaps[number],
                stint: latestStints[number],
                pitCount: max(0, (stintCounts[number] ?? 1) - 1)
            )
        }
        .sorted {
            if $0.position == $1.position { return $0.driver.driverNumber < $1.driver.driverNumber }
            return $0.position < $1.position
        }
    }

    static func filter(
        _ rows: [LeaderboardEntry], query: String,
        favoritesOnly: Bool, favorites: Set<Int>
    ) -> [LeaderboardEntry] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return rows.filter { entry in
            if favoritesOnly && !favorites.contains(entry.driver.driverNumber) { return false }
            guard !term.isEmpty else { return true }
            let driver = entry.driver
            return driver.fullName.lowercased().contains(term)
                || driver.displayName.lowercased().contains(term)
                || driver.nameAcronym.lowercased().contains(term)
                || driver.teamName.lowercased().contains(term)
                || driver.chineseName.contains(term)
                || driver.teamChineseName.contains(term)
                || String(driver.driverNumber).contains(term)
        }
    }

    private static func newest<T: Hashable>(_ values: [T], by date: (T) -> Date) -> [Int: T] {
        var result = [Int: T]()
        for value in values {
            guard let number = driverNumber(of: value) else { continue }
            if let current = result[number], date(current) > date(value) { continue }
            result[number] = value
        }
        return result
    }

    private static func driverNumber<T>(of value: T) -> Int? {
        if let value = value as? PositionUpdate { return value.driverNumber }
        if let value = value as? IntervalUpdate { return value.driverNumber }
        if let value = value as? LapUpdate { return value.driverNumber }
        return nil
    }
}

enum TimingFormat {
    static func lap(_ seconds: Double?) -> String {
        guard let seconds, seconds > 0 else { return "—" }
        let minutes = Int(seconds) / 60
        let remainder = seconds - Double(minutes * 60)
        return String(format: "%d:%06.3f", minutes, remainder)
    }

    static func sector(_ seconds: Double?) -> String {
        guard let seconds else { return "—" }
        return String(format: "%.3f", seconds)
    }

    static func gap(_ value: NumberOrString?, position: Int) -> String {
        if position == 1 { return "领跑者" }
        guard let value else { return "—" }
        if let number = value.number { return String(format: "+%.3f", number) }
        return value.text?.replacingOccurrences(of: "LAP", with: "圈") ?? "—"
    }

    static func interval(_ value: NumberOrString?) -> String {
        guard let value else { return "" }
        if let number = value.number { return "前车 +\(String(format: "%.3f", number))" }
        return value.text ?? ""
    }

    static func intervalValue(_ value: NumberOrString?) -> String {
        guard let value else { return "—" }
        if let number = value.number { return String(format: "+%.3f", number) }
        return value.text?.replacingOccurrences(of: "LAP", with: "圈") ?? "—"
    }

    static func compound(_ value: String?) -> String {
        switch value?.uppercased() {
        case "SOFT": return "软胎"
        case "MEDIUM": return "中性胎"
        case "HARD": return "硬胎"
        case "INTERMEDIATE": return "半雨胎"
        case "WET": return "全雨胎"
        default: return "未知胎"
        }
    }

    static func tyreAge(entry: LeaderboardEntry) -> Int? {
        guard let stint = entry.stint, let lap = entry.lap else { return nil }
        return max(0, stint.tyreAgeAtStart ?? 0) + max(0, lap.lapNumber - stint.lapStart + 1)
    }

    static func shortDate(_ date: Date) -> String {
        date.formatted(.dateTime.month(.abbreviated).day().hour().minute().locale(Locale(identifier: "zh_CN")))
    }

    static func dayNumber(_ date: Date?) -> String {
        guard let date else { return "--" }
        let formatter = DateFormatter()
        formatter.dateFormat = "dd"
        return formatter.string(from: date)
    }

    static func weekdayShort(_ date: Date?) -> String {
        guard let date else { return "待定" }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "EEE"
        return formatter.string(from: date)
    }

    static func monthTitle(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月"
        return formatter.string(from: date)
    }

    static func weekendRange(start: Date, end: Date) -> String {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日"
        let first = formatter.string(from: start)
        let startMonth = calendar.component(.month, from: start)
        let endMonth = calendar.component(.month, from: end)
        if startMonth == endMonth {
            formatter.dateFormat = "d日"
        }
        return "\(first) – \(formatter.string(from: end))"
    }

    static func day(_ date: Date?) -> String {
        date?.formatted(.dateTime.day().locale(Locale(identifier: "zh_CN"))) ?? "--"
    }

    static func month(_ date: Date?) -> String {
        date?.formatted(.dateTime.month(.abbreviated).locale(Locale(identifier: "zh_CN"))) ?? "待定"
    }

    static func countdown(to date: Date?, from now: Date) -> String {
        guard let date else { return "时间待定" }
        let seconds = max(0, Int(date.timeIntervalSince(now)))
        let days = seconds / 86_400
        let hours = (seconds % 86_400) / 3_600
        let minutes = (seconds % 3_600) / 60
        if days > 0 { return "还有 \(days) 天 \(hours) 小时" }
        if hours > 0 { return "还有 \(hours) 小时 \(minutes) 分钟" }
        return seconds == 0 ? "即将开始" : "还有 \(max(1, minutes)) 分钟"
    }

    static func fullDate(_ date: Date?) -> String {
        guard let date else { return "时间待定" }
        return date.formatted(.dateTime.year().month().day().weekday(.wide).hour().minute().locale(Locale(identifier: "zh_CN")))
    }
}
