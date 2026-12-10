import Foundation

enum RaceMatching {
    static func race(for weekend: RaceWeekend, in races: [Race]) -> Race? {
        let candidates = races.filter { $0.season == String(weekend.year) }
        if let meetingName = weekend.meeting?.meetingName,
           let match = candidates.first(where: { $0.raceName == meetingName }) {
            return match
        }
        if let circuitID = circuitID(for: weekend.circuitName),
           let match = candidates.first(where: { $0.Circuit.circuitId == circuitID }) {
            return match
        }
        let target = normalize(weekend.circuitName)
        return candidates.first {
            normalize($0.Circuit.circuitName) == target
        }
    }

    static func circuitID(for name: String) -> String? {
        let key = name.lowercased()
        let ids: [(String, String)] = [
            ("albert park", "albert_park"), ("shanghai", "shanghai"), ("suzuka", "suzuka"),
            ("miami", "miami"), ("gilles villeneuve", "villeneuve"), ("monaco", "monaco"),
            ("catalunya", "catalunya"), ("red bull ring", "red_bull_ring"),
            ("silverstone", "silverstone"), ("spa-francorchamps", "spa"),
            ("hungaroring", "hungaroring"), ("zandvoort", "zandvoort"), ("monza", "monza"),
            ("madring", "madring"), ("madrid", "madring"), ("baku", "baku"),
            ("sepang", "sepang"), ("marina bay", "marina_bay"), ("americas", "americas"),
            ("rodríguez", "rodriguez"), ("rodriguez", "rodriguez"),
            ("josé carlos pace", "interlagos"), ("interlagos", "interlagos"),
            ("las vegas", "vegas"), ("lusail", "losail"), ("losail", "losail"),
            ("yas marina", "yas_marina"), ("bahrain", "bahrain"), ("jeddah", "jeddah"),
            ("imola", "imola")
        ]
        return ids.first(where: { key.contains($0.0) })?.1
    }

    private static func normalize(_ value: String) -> String {
        value.lowercased().folding(options: .diacriticInsensitive, locale: .current)
            .filter { $0.isLetter || $0.isNumber }
    }
}
