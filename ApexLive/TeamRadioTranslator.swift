import Foundation

enum TeamRadioTranslator {
    static func chinese(for english: String) async throws -> String {
        var components = URLComponents(string: "https://api.mymemory.translated.net/get")
        components?.queryItems = [
            URLQueryItem(name: "q", value: english),
            URLQueryItem(name: "langpair", value: "en|zh-CN")
        ]
        guard let url = components?.url else { throw failure("翻译地址无效。") }
        let (data, response) = try await URLSession.shared.data(from: url)
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            throw failure("中文翻译服务暂时不可用。")
        }
        return try parse(data)
    }

    static func parse(_ data: Data) throws -> String {
        guard let root = try JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw failure("中文翻译响应格式无效。")
        }
        let status = (root["responseStatus"] as? Int) ?? Int(root["responseStatus"] as? String ?? "") ?? 200
        guard status == 200,
              let response = root["responseData"] as? [String: Any],
              let text = response["translatedText"] as? String,
              !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty,
              text != "PLEASE SELECT TWO DISTINCT LANGUAGES",
              !text.uppercased().contains("MYMEMORY WARNING") else {
            throw failure("中文翻译结果为空或公共翻译额度已用尽。")
        }
        return text
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&#39;", with: "'")
            .replacingOccurrences(of: "&lt;", with: "<")
            .replacingOccurrences(of: "&gt;", with: ">")
            .replacingOccurrences(of: "&amp;", with: "&")
    }

    private static func failure(_ message: String) -> NSError {
        NSError(domain: "ApexLive.TeamRadioTranslator", code: 1, userInfo: [NSLocalizedDescriptionKey: message])
    }
}
