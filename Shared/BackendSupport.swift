//
//  BackendSupport.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import Foundation

struct BackendPairingPayload: Decodable, Equatable {
    let url: String
    let token: String

    static func parse(_ rawValue: String) throws -> BackendPairingPayload {
        let trimmed = rawValue.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let data = trimmed.data(using: .utf8) else {
            throw PairingPayloadError.invalid
        }

        do {
            let payload = try JSONDecoder().decode(BackendPairingPayload.self, from: data)
            guard URL(string: payload.url)?.host != nil, payload.token.isEmpty == false else {
                throw PairingPayloadError.invalid
            }
            return payload
        } catch {
            throw PairingPayloadError.invalid
        }
    }
}

enum PairingPayloadError: Error {
    case invalid
}

struct BackendHealthStatus: Decodable, Equatable {
    let ok: Bool
    let service: String?
    let version: String?
    let host: String?
    let port: Int?
    let watchURL: String?
    let codexPath: String?
    let codexAvailable: Bool?
    let tokenConfigured: Bool?
    let historyPath: String?
    let debug: Bool?
    let pairingEnabled: Bool?
}

struct BackendHealthClient {
    private let session: URLSession
    private let decoder = JSONDecoder()

    init(session: URLSession = .shared) {
        self.session = session
    }

    func fetchHealth(baseURLString: String) async throws -> BackendHealthStatus {
        var request = try request(
            baseURLString: baseURLString,
            path: "health"
        )
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        return try await send(request)
    }

    func fetchDiagnostics(baseURLString: String, bearerToken: String) async throws -> BackendHealthStatus {
        let trimmedToken = bearerToken.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedToken.isEmpty == false else {
            throw UsageProviderError.invalidConfiguration(String(localized: "Enter backend token."))
        }

        var request = try request(
            baseURLString: baseURLString,
            path: "v1/diagnostics"
        )
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        request.setValue("Bearer \(trimmedToken)", forHTTPHeaderField: "Authorization")

        return try await send(request)
    }

    private func request(baseURLString: String, path: String) throws -> URLRequest {
        let trimmedURL = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let baseURL = URL(string: trimmedURL), baseURL.scheme != nil, baseURL.host != nil else {
            throw UsageProviderError.invalidConfiguration(String(localized: "Enter a valid backend URL."))
        }

        var request = URLRequest(url: baseURL.appending(path: path))
        request.httpMethod = "GET"
        request.timeoutInterval = 8
        return request
    }

    private func send(_ request: URLRequest) async throws -> BackendHealthStatus {
        do {
            let (data, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                throw UsageProviderError.offline
            }
            guard httpResponse.statusCode == 200 else {
                if httpResponse.statusCode == 401 {
                    throw UsageProviderError.unauthorized
                }
                throw UsageProviderError.offline
            }
            return try decoder.decode(BackendHealthStatus.self, from: data)
        } catch let error as UsageProviderError {
            throw error
        } catch let error as DecodingError {
            throw error
        } catch {
            throw UsageProviderError.offline
        }
    }
}
