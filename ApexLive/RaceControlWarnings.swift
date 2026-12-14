import Foundation

struct DriverWarningSummary: Hashable {
    var trackLimits = 0
    var deletedLaps = 0
    var flags = 0
    var investigations = 0
    var penalties = 0

    var total: Int { trackLimits + flags + investigations + penalties }
    var warningTotal: Int { trackLimits + flags }
    var primaryText: String {
        if trackLimits > 0 { return "赛道限制 \(trackLimits)" }
        if flags > 0 { return "旗帜警告 \(flags)" }
        if investigations > 0 { return "调查 \(investigations)" }
        if penalties > 0 { return "处罚 \(penalties)" }
        if deletedLaps > 0 { return "圈速取消 \(deletedLaps)" }
        return "无赛会警告"
    }
}

enum RaceControlAnalyzer {
    static func summaries(_ messages: [RaceControlMessage]) -> [Int: DriverWarningSummary] {
        var result: [Int: DriverWarningSummary] = [:]
        for message in messages {
            let numbers = driverNumbers(message)
            guard !numbers.isEmpty else { continue }
            let text = message.message.uppercased()
            if text.contains("NO FURTHER ACTION") || text.contains("PENALTY SERVED") || text.contains("PENALTY HAS BEEN SERVED") { continue }
            for number in numbers {
                var summary = result[number] ?? DriverWarningSummary()
                if text.contains("DELETED") && text.contains("TRACK LIMITS") {
                    summary.deletedLaps += 1
                } else if text.contains("BLACK AND WHITE") && text.contains("TRACK LIMITS") {
                    summary.trackLimits += 1
                } else if text.contains("PENALTY") || text.contains("PENALISED") || text.contains("DISQUALIFIED") {
                    summary.penalties += 1
                } else if text.contains("INVESTIGATION") || text.contains("INVESTIGATED") || text.contains("NOTED") {
                    summary.investigations += 1
                } else if text.contains("TRACK LIMITS") {
                    summary.trackLimits += 1
                } else if text.contains("BLACK AND WHITE") || text.contains("BLUE FLAG") {
                    summary.flags += 1
                } else {
                    continue
                }
                result[number] = summary
            }
        }
        return result
    }

    private static func driverNumbers(_ message: RaceControlMessage) -> Set<Int> {
        var numbers = Set(message.driverNumber.map { [$0] } ?? [])
        let text = message.message.uppercased()
        guard let regex = try? NSRegularExpression(pattern: #"(?:CARS?|AND)\s+(\d+)\s+\([A-Z]{3}\)"#) else { return numbers }
        let range = NSRange(location: 0, length: text.utf16.count)
        for match in regex.matches(in: text, range: range) {
            guard let value = Range(match.range(at: 1), in: text), let number = Int(text[value]) else { continue }
            numbers.insert(number)
        }
        return numbers
    }
}
