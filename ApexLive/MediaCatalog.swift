import Foundation

enum MediaCatalog {
    static func teamKey(_ teamName: String) -> String? {
        let key = teamName.lowercased()
        if key.contains("red bull racing") || key == "red bull" { return "redbullracing" }
        if key.contains("racing bulls") || key.contains("rb f1") { return "racingbulls" }
        if key.contains("mclaren") { return "mclaren" }
        if key.contains("ferrari") { return "ferrari" }
        if key.contains("mercedes") { return "mercedes" }
        if key.contains("aston martin") { return "astonmartin" }
        if key.contains("alpine") { return "alpine" }
        if key.contains("williams") { return "williams" }
        if key.contains("haas") { return "haas" }
        if key.contains("audi") || key.contains("sauber") { return "audi" }
        if key.contains("cadillac") { return "cadillac" }
        return nil
    }

    static func teamAssetName(_ teamName: String) -> String? {
        teamKey(teamName).map { "team_" + $0 }
    }

    static func driverAssetName(_ code: String) -> String {
        "driver_" + code.uppercased()
    }

    static func teamLogoURL(teamName: String) -> URL? {
        guard let key = teamKey(teamName) else { return nil }
        return URL(string: "https://media.formula1.com/image/upload/c_lfill,w_440/q_auto/v1740000001/common/f1/2026/\(key)/2026\(key)logowhite.webp")
    }

    static func trackImageURL(circuitName: String, remoteURL: String? = nil) -> URL? {
        if let remoteURL,
           let url = URL(string: remoteURL.replacingOccurrences(of: " ", with: "%20")),
           url.scheme == "https" { return url }
        let key = circuitName.lowercased()
        let names: [(String, String)] = [
            ("albert park", "Australia"), ("shanghai", "China"), ("suzuka", "Japan"),
            ("miami", "Miami"), ("gilles villeneuve", "Canada"), ("monaco", "Monaco"),
            ("catalunya", "Spain"), ("red bull ring", "Austria"), ("silverstone", "Great Britain"),
            ("spa-francorchamps", "Belgium"), ("hungaroring", "Hungary"), ("zandvoort", "Netherlands"),
            ("monza", "Italy"), ("madring", "Madrid"), ("baku", "Azerbaijan"),
            ("sepang", "Malaysia"), ("marina bay", "Singapore"), ("americas", "USA"),
            ("rodríguez", "Mexico"), ("rodriguez", "Mexico"), ("interlagos", "Brazil"),
            ("josé carlos pace", "Brazil"), ("las vegas", "Las Vegas"),
            ("lusail", "Qatar"), ("losail", "Qatar"), ("yas marina", "Abu Dhabi"),
            ("bahrain", "Bahrain"), ("jeddah", "Saudi Arabia"), ("imola", "Emilia Romagna")
        ]
        guard let imageName = names.first(where: { key.contains($0.0) })?.1,
              let encoded = imageName.addingPercentEncoding(withAllowedCharacters: .urlPathAllowed) else { return nil }
        return URL(string: "https://media.formula1.com/content/dam/fom-website/2018-redesign-assets/Track%20icons%204x3/\(encoded)%20carbon.png")
    }
}
