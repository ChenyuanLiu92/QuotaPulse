//
//  BackendConnectionTester.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import Foundation

enum BackendConnectionTestState: Equatable {
    case idle
    case testing
    case success(String)
    case failure(String)

    var message: String? {
        switch self {
        case .idle:
            nil
        case .testing:
            String(localized: "Testing connection...")
        case .success(let message), .failure(let message):
            message
        }
    }

    var isTesting: Bool {
        if case .testing = self {
            return true
        }
        return false
    }
}

struct BackendConnectionTester {
    private let session: URLSession

    init(session: URLSession = .shared) {
        self.session = session
    }

    func test(baseURLString: String, bearerToken: String) async -> BackendConnectionTestState {
        let trimmedURL = baseURLString.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let baseURL = URL(string: trimmedURL), baseURL.scheme != nil, baseURL.host != nil else {
            return .failure(String(localized: "URL invalid. Use http://<mac-ip>:8787."))
        }

        let trimmedToken = bearerToken.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedToken.isEmpty else {
            return .failure(String(localized: "Token missing. Paste the backend token."))
        }

        let healthResult = await testHealth(baseURL: baseURL)
        if case .failure = healthResult {
            return healthResult
        }

        let provider = NetworkCodexUsageProvider(
            baseURL: baseURL,
            bearerToken: trimmedToken,
            session: session
        )

        do {
            let snapshot = try await provider.fetchUsage()
            let account = snapshot.accountSummary?.accountLabel ?? "Codex"
            return .success("Connected: \(account)")
        } catch let error as UsageProviderError {
            switch error {
            case .unauthorized:
                return .failure(String(localized: "Token rejected. Check backend token."))
            case .backendUnavailable(let message):
                return .failure(message?.isEmpty == false ? message! : String(localized: "Backend reached, but Codex is not signed in."))
            case .transport, .offline:
                return .failure(String(localized: "Backend unreachable. Check Mac IP and server."))
            case .invalidConfiguration(let message):
                return .failure(message)
            case .invalidResponse:
                return .failure(String(localized: "Backend reached, but response is invalid."))
            }
        } catch {
            return .failure(String(localized: "Unexpected connection error."))
        }
    }

    private func testHealth(baseURL: URL) async -> BackendConnectionTestState {
        var request = URLRequest(url: baseURL.appending(path: "health"))
        request.httpMethod = "GET"
        request.timeoutInterval = 8
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        do {
            let (_, response) = try await session.data(for: request)
            guard let httpResponse = response as? HTTPURLResponse else {
                return .failure(String(localized: "Backend health response is invalid."))
            }
            guard httpResponse.statusCode == 200 else {
                return .failure(String(localized: "Backend health failed: HTTP \(httpResponse.statusCode)."))
            }
            return .success(String(localized: "Backend reachable."))
        } catch {
            return .failure(String(localized: "Backend unreachable. Check Mac IP and server."))
        }
    }
}
