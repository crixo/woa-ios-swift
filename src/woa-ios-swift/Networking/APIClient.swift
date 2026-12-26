import Foundation
import os

struct APIClient {
    private let baseURL: String
    private let session: URLSession

    init(baseURL: String, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.session = session
    }

    func send<Response: Decodable>(
        _ responseType: Response.Type,
        path: String,
        method: String = "GET",
        queryItems: [URLQueryItem] = [],
        body: Data? = nil,
        token: String
    ) async throws -> Response {
        let request = try makeRequest(
            path: path,
            method: method,
            queryItems: queryItems,
            body: body,
            token: token
        )

        AppLogger.networking.info("API request started")
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch {
            guard !Task.isCancelled else {
                throw CancellationError()
            }
            AppLogger.networking.error("API request failed")
            throw APIClientError.transport(error)
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            AppLogger.networking.error("API returned a non-HTTP response")
            throw APIClientError.invalidResponse
        }
        guard (200..<300).contains(httpResponse.statusCode) else {
            AppLogger.networking.error(
                "API request returned status \(httpResponse.statusCode, privacy: .public)"
            )
            throw APIClientError.httpStatus(httpResponse.statusCode)
        }

        do {
            let decoded = try JSONDecoder().decode(responseType, from: data)
            AppLogger.networking.info("API request succeeded")
            return decoded
        } catch {
            AppLogger.networking.error("API response decoding failed")
            throw APIClientError.decoding(error)
        }
    }

    func makeRequest(
        path: String,
        method: String,
        queryItems: [URLQueryItem],
        body: Data?,
        token: String
    ) throws -> URLRequest {
        print(baseURL)
        guard var components = URLComponents(string: baseURL),
              let scheme = components.scheme?.lowercased(),
              let host = components.host,
              !host.isEmpty,
              scheme == "https" || (scheme == "http" && host.lowercased() == "localhost")
        else {
            throw APIClientError.invalidBaseURL
        }

        let basePath = components.path.hasSuffix("/")
            ? String(components.path.dropLast())
            : components.path
        let relativePath = path.hasPrefix("/") ? String(path.dropFirst()) : path
        components.path = "\(basePath)/\(relativePath)"
        components.queryItems = (components.queryItems ?? []) + queryItems

        guard let url = components.url else {
            throw APIClientError.invalidBaseURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        if let body {
            request.httpBody = body
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        }
        return request
    }
}

private enum APIClientError: Error {
    case invalidBaseURL
    case invalidResponse
    case httpStatus(Int)
    case transport(Error)
    case decoding(Error)
}
