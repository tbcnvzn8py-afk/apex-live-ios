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
        do {
            return try await fetch(base: "https://api.openf1.org/v1/", path: endpoint, query: query)
        } catch APIError.http(let code) where code == 404 {
            return []
        }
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

        for attempt in 0..<3 {
            do {
                let (data, response) = try await session.data(for: request)
                guard let http = response as? HTTPURLResponse else { throw APIError.badResponse }
                if [429, 500, 502, 503, 504].contains(http.statusCode), attempt < 2 {
                    let retryAfter = Double(http.value(forHTTPHeaderField: "Retry-After") ?? "")
                    await Self.backoff(attempt: attempt, retryAfter: retryAfter)
                    continue
                }
                guard 200..<300 ~= http.statusCode else { throw APIError.http(http.statusCode) }
                do { return try Self.decoder.decode(T.self, from: data) }
                catch { throw APIError.decoding }
            } catch let error as APIError {
                throw error
            } catch {
                guard attempt < 2, Self.isRetryable(error) else { throw error }
                await Self.backoff(attempt: attempt, retryAfter: nil)
            }
        }
        throw APIError.badResponse
    }

    private static func backoff(attempt: Int, retryAfter: Double?) async {
        let seconds = retryAfter ?? min(4, 0.75 * pow(2, Double(attempt)))
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }

    private static func isRetryable(_ error: Error) -> Bool {
        guard let error = error as? URLError else { return false }
        switch error.code {
        case .timedOut, .cannotConnectToHost, .cannotFindHost, .networkConnectionLost,
             .notConnectedToInternet, .dnsLookupFailed, .resourceUnavailable:
            return true
        default:
            return false
        }
    }

    static var decoder: JSONDecoder {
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
    }
}

enum OpenF1Query {
    static func session(_ key: Int) -> [URLQueryItem] {
        [URLQueryItem(name: "session_key", value: String(key))]
    }

    static func meeting(_ key: Int) -> [URLQueryItem] {
        [URLQueryItem(name: "meeting_key", value: String(key))]
    }

    static func sinceMeeting(_ field: String, _ date: Date, meetingKey: Int) -> [URLQueryItem] {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return meeting(meetingKey) + [URLQueryItem(name: "\(field)>=", value: formatter.string(from: date))]
    }

    static func since(_ field: String, _ date: Date, sessionKey: Int) -> [URLQueryItem] {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime]
        return session(sessionKey) + [URLQueryItem(name: "\(field)>=", value: formatter.string(from: date))]
    }
}
