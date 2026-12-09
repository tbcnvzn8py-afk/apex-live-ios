import Foundation

enum APIError: LocalizedError {
    case badURL
    case badResponse
    case http(Int)
    case decoding

    var errorDescription: String? {
        switch self {
        case .badURL, .badResponse: return "数据服务返回了无法识别的响应。"
        case .http(let code): return "数据服务暂时不可用（HTTP \(code)）。"
        case .decoding: return "数据格式已变化，请更新应用。"
        }
    }
}

struct APIClient {
    private let session: URLSession

    init() {
        let configuration = URLSessionConfiguration.default
        configuration.timeoutIntervalForRequest = 35
        configuration.timeoutIntervalForResource = 60
        configuration.requestCachePolicy = .reloadIgnoringLocalCacheData
        configuration.urlCache = nil
        configuration.httpAdditionalHeaders = ["Accept": "application/json"]
        session = URLSession(configuration: configuration)
    }

    func openF1<T: Decodable>(_ endpoint: String, query: [URLQueryItem]) async throws -> [T] {
        try await fetch(base: "https://api.openf1.org/v1/", path: endpoint, query: query)
    }

    func jolpica<T: Decodable>(_ endpoint: String) async throws -> T {
        try await fetch(base: "https://api.jolpi.ca/ergast/f1/", path: endpoint, query: [])
    }

    private func fetch<T: Decodable>(base: String, path: String, query: [URLQueryItem]) async throws -> T {
        guard var components = URLComponents(string: base + path) else { throw APIError.badURL }
        components.queryItems = query.isEmpty ? nil : query
        guard let url = components.url else { throw APIError.badURL }
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadIgnoringLocalCacheData

        let (data, response): (Data, URLResponse)
        do { (data, response) = try await session.data(for: request) }
        catch { throw error }
        guard let http = response as? HTTPURLResponse else { throw APIError.badResponse }
        guard 200..<300 ~= http.statusCode else { throw APIError.http(http.statusCode) }

        do { return try Self.decoder.decode(T.self, from: data) }
        catch { throw APIError.decoding }
    }

    static let decoder: JSONDecoder = {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        decoder.dateDecodingStrategy = .custom { decoder in
            let box = try decoder.singleValueContainer()
            let value = try box.decode(String.self)
            let formatter = ISO8601DateFormatter()
            formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
            if let date = formatter.date(from: value) { return date }
            formatter.formatOptions = [.withInternetDateTime]
            if let date = formatter.date(from: value) { return date }
            throw DecodingError.dataCorruptedError(in: box, debugDescription: "Invalid ISO-8601 date: \(value)")
        }
        return decoder
    }()
}

enum OpenF1Query {
    static func session(_ key: Int) -> [URLQueryItem] {
        [URLQueryItem(name: "session_key", value: String(key))]
    }

    static func since(_ field: String, _ date: Date, sessionKey: Int) -> [URLQueryItem] {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return session(sessionKey) + [URLQueryItem(name: "\(field)>=", value: formatter.string(from: date))]
    }
}
