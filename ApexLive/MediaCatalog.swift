import Foundation

enum MediaCatalog {
    static func teamLogoURL(teamName: String) -> URL? {
        let key = teamName.lowercased()
        let slugs = [
            "mclaren": "mclaren", "ferrari": "ferrari", "red bull racing": "red-bull-racing",
            "mercedes": "mercedes", "aston martin": "aston-martin", "alpine": "alpine",
            "williams": "williams", "racing bulls": "racing-bulls", "haas": "haas",
            "sauber": "kick-sauber"
        ]
        guard let slug = slugs.first(where: { key.contains($0.key) })?.value else { return nil }
        return URL(string: "https://media.formula1.com/content/dam/fom-website/teams/2025/\(slug)-logo.png")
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
