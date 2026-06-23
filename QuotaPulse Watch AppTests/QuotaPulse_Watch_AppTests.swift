//
//  QuotaPulse_Watch_AppTests.swift
//  QuotaPulse Watch AppTests
//
//  Created by David Liu on 2026/6/18.
//

import XCTest
@testable import QuotaPulse_Watch_App

final class QuotaPulse_Watch_AppTests: XCTestCase {

    func testMockProviderReturnsCodexSnapshot() async throws {
        let fixedDate = Date(timeIntervalSince1970: 1_803_000_000)
        let provider = MockCodexUsageProvider(
            baseRemainingPercent: 0.68,
            responseDelayNanoseconds: 0,
            now: { fixedDate }
        )

        let snapshot = try await provider.fetchUsage()

        XCTAssertEqual(snapshot.provider, .codex)
        XCTAssertTrue(snapshot.isAvailable)
        XCTAssertEqual(snapshot.accountSummary?.planName, "Plus")
        XCTAssertEqual(snapshot.limits.count, 5)
        XCTAssertTrue(snapshot.limits.contains { $0.kind == .codexFiveHour && $0.title == "5h limit" })
        XCTAssertTrue(snapshot.limits.contains { $0.kind == .sparkWeekly && $0.title == "Spark Weekly" })
        XCTAssertEqual(snapshot.trend.count, 7)
        XCTAssertNotNil(snapshot.lastUpdatedAt)
        XCTAssertEqual(snapshot.health, .healthy)
    }

    @MainActor
    func testInitialStateStartsEmptyWithoutCache() {
        let viewModel = UsageDashboardViewModel(
            codexProvider: StubUsageProvider(result: .failure(.offline)),
            snapshotCache: .disabled
        )

        XCTAssertNil(viewModel.codexSnapshot)
        XCTAssertTrue(viewModel.snapshots.isEmpty)
        XCTAssertFalse(viewModel.isShowingStaleData)
    }

    @MainActor
    func testInitialStateRestoresCachedSnapshotAsStale() {
        let fixedDate = Date(timeIntervalSince1970: 1_803_000_000)
        let snapshot = Self.makeSnapshot(lastUpdatedAt: fixedDate, remainingPercent: 0.42)
        let cache = UsageSnapshotCache(loadSnapshot: { snapshot }, saveSnapshot: { _ in })

        let viewModel = UsageDashboardViewModel(
            codexProvider: StubUsageProvider(result: .failure(.offline)),
            snapshotCache: cache
        )

        XCTAssertEqual(viewModel.codexSnapshot, snapshot)
        XCTAssertTrue(viewModel.isShowingStaleData)
    }

    @MainActor
    func testRefreshSuccessReplacesCodexSnapshot() async {
        let fixedDate = Date(timeIntervalSince1970: 1_803_000_000)
        let snapshot = Self.makeSnapshot(lastUpdatedAt: fixedDate, remainingPercent: 0.22)
        var savedSnapshot: UsageSnapshot?
        let cache = UsageSnapshotCache(loadSnapshot: { nil }, saveSnapshot: { savedSnapshot = $0 })
        let viewModel = UsageDashboardViewModel(
            codexProvider: StubUsageProvider(result: .success(snapshot)),
            snapshotCache: cache
        )

        await viewModel.refreshCodexUsage()

        XCTAssertEqual(viewModel.codexSnapshot, snapshot)
        XCTAssertEqual(savedSnapshot, snapshot)
        XCTAssertEqual(viewModel.snapshots.count, 1)
        XCTAssertEqual(viewModel.codexSnapshot?.limits.first?.title, "5h limit")
        XCTAssertFalse(viewModel.isShowingStaleData)

        if case .success = viewModel.refreshState {
            return
        }

        XCTFail("Expected refresh success state.")
    }

    @MainActor
    func testRefreshFailureKeepsExistingSnapshot() async {
        let cachedSnapshot = Self.makeSnapshot(lastUpdatedAt: Date(timeIntervalSince1970: 1_803_000_000), remainingPercent: 0.5)
        let viewModel = UsageDashboardViewModel(
            codexProvider: StubUsageProvider(result: .failure(UsageProviderError.offline)),
            snapshotCache: UsageSnapshotCache(loadSnapshot: { cachedSnapshot }, saveSnapshot: { _ in })
        )
        let originalSnapshot = viewModel.codexSnapshot

        await viewModel.refreshCodexUsage()

        XCTAssertEqual(viewModel.codexSnapshot, originalSnapshot)
        XCTAssertTrue(viewModel.isShowingStaleData)

        if case .failed(let message) = viewModel.refreshState {
            XCTAssertEqual(message, UsageProviderError.offline.userMessage)
            return
        }

        XCTFail("Expected refresh failure state.")
    }

    @MainActor
    func testRefreshUnauthorizedShowsActionableMessage() async {
        let viewModel = UsageDashboardViewModel(
            codexProvider: StubUsageProvider(result: .failure(UsageProviderError.unauthorized)),
            snapshotCache: .disabled
        )

        await viewModel.refreshCodexUsage()

        if case .failed(let message) = viewModel.refreshState {
            XCTAssertEqual(message, "Token rejected. Check backend token.")
            return
        }

        XCTFail("Expected refresh failure state.")
    }

    @MainActor
    func testInitialRefreshOnlyRunsOnce() async {
        let provider = CountingUsageProvider()
        let viewModel = UsageDashboardViewModel(codexProvider: provider, snapshotCache: .disabled)

        await viewModel.refreshCodexUsageIfNeeded()
        await viewModel.refreshCodexUsageIfNeeded()

        XCTAssertEqual(provider.callCount, 1)
    }

    @MainActor
    func testNetworkProviderParsesBackendSnapshot() async throws {
        URLProtocolStub.handler = { request in
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            return (response, Self.backendSnapshotJSON)
        }

        let provider = NetworkCodexUsageProvider(
            baseURL: URL(string: "http://example.test")!,
            bearerToken: "test-token",
            session: makeStubbedSession()
        )

        let snapshot = try await provider.fetchUsage()

        XCTAssertEqual(snapshot.provider, .codex)
        XCTAssertEqual(snapshot.accountSummary?.accountLabel, "user@example.com")
        XCTAssertEqual(snapshot.accountSummary?.planName, "Plus")
        XCTAssertEqual(snapshot.limits.count, 4)
        XCTAssertEqual(snapshot.limits[0].kind, .codexFiveHour)
        XCTAssertEqual(try XCTUnwrap(snapshot.limits[0].remainingPercent), 0.96, accuracy: 0.001)
        XCTAssertEqual(snapshot.limits[1].title, "Weekly limit")
        XCTAssertEqual(snapshot.trend.count, 1)
        XCTAssertEqual(snapshot.usageSummary?.lifetimeTokens, 1_493_011_337)
        XCTAssertEqual(snapshot.usageBars.count, 2)
        XCTAssertEqual(snapshot.usageBars[0].segments.first?.kind, .total)
        XCTAssertEqual(snapshot.usageBars[1].segments.first?.kind, .cli)
        XCTAssertEqual(snapshot.health, .healthy)
    }

    @MainActor
    func testNetworkProviderThrowsUnauthorized() async {
        URLProtocolStub.handler = { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 401,
                httpVersion: nil,
                headerFields: nil
            )!
            return (response, Data())
        }

        let provider = NetworkCodexUsageProvider(
            baseURL: URL(string: "http://example.test")!,
            bearerToken: "wrong-token",
            session: makeStubbedSession()
        )

        do {
            _ = try await provider.fetchUsage()
            XCTFail("Expected unauthorized error.")
        } catch let error as UsageProviderError {
            XCTAssertEqual(error, .unauthorized)
        } catch {
            XCTFail("Expected UsageProviderError.unauthorized, got \(error).")
        }
    }

    @MainActor
    func testNetworkProviderThrowsBackendUnavailableMessage() async {
        URLProtocolStub.handler = { request in
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 502,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            let data = #"{"error":"codex_unavailable","message":"Codex app-server is not running"}"#.data(using: .utf8)!
            return (response, data)
        }

        let provider = NetworkCodexUsageProvider(
            baseURL: URL(string: "http://example.test")!,
            bearerToken: "test-token",
            session: makeStubbedSession()
        )

        do {
            _ = try await provider.fetchUsage()
            XCTFail("Expected backend unavailable error.")
        } catch let error as UsageProviderError {
            XCTAssertEqual(error, .backendUnavailable("Codex backend is unavailable."))
            XCTAssertEqual(error.userMessage, "Codex backend is unavailable.")
        } catch {
            XCTFail("Expected UsageProviderError.backendUnavailable, got \(error).")
        }
    }

    func testBackendHealthClientFetchesMinimalHealth() async throws {
        URLProtocolStub.handler = { request in
            XCTAssertEqual(request.url?.path, "/health")
            XCTAssertNil(request.value(forHTTPHeaderField: "Authorization"))
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            let data = #"{"ok":true,"service":"quotapulse-codex-backend","version":"0.2"}"#.data(using: .utf8)!
            return (response, data)
        }

        let client = BackendHealthClient(session: makeStubbedSession())
        let health = try await client.fetchHealth(baseURLString: "http://example.test")

        XCTAssertTrue(health.ok)
        XCTAssertEqual(health.service, "quotapulse-codex-backend")
        XCTAssertEqual(health.version, "0.2")
        XCTAssertNil(health.codexPath)
    }

    func testBackendHealthClientFetchesTokenProtectedDiagnostics() async throws {
        URLProtocolStub.handler = { request in
            XCTAssertEqual(request.url?.path, "/v1/diagnostics")
            XCTAssertEqual(request.value(forHTTPHeaderField: "Authorization"), "Bearer test-token")
            let response = HTTPURLResponse(
                url: request.url!,
                statusCode: 200,
                httpVersion: nil,
                headerFields: ["Content-Type": "application/json"]
            )!
            let data = """
                {
                  "ok": true,
                  "service": "quotapulse-codex-backend",
                  "version": "0.2",
                  "host": "127.0.0.1",
                  "port": 8787,
                  "watchURL": "http://127.0.0.1:8787",
                  "codexPath": "/usr/local/bin/codex",
                  "codexAvailable": true,
                  "tokenConfigured": true,
                  "historyPath": "/Users/test/.quotapulse/codex_history.json",
                  "debug": false,
                  "pairingEnabled": false
                }
                """.data(using: .utf8)!
            return (response, data)
        }

        let client = BackendHealthClient(session: makeStubbedSession())
        let diagnostics = try await client.fetchDiagnostics(
            baseURLString: "http://example.test",
            bearerToken: " test-token "
        )

        XCTAssertEqual(diagnostics.watchURL, "http://127.0.0.1:8787")
        XCTAssertEqual(diagnostics.codexPath, "/usr/local/bin/codex")
        XCTAssertEqual(diagnostics.codexAvailable, true)
    }

    func testBackendHealthClientDiagnosticsRequiresToken() async {
        let client = BackendHealthClient(session: makeStubbedSession())

        do {
            _ = try await client.fetchDiagnostics(baseURLString: "http://example.test", bearerToken: " ")
            XCTFail("Expected invalid configuration.")
        } catch let error as UsageProviderError {
            XCTAssertEqual(error, .invalidConfiguration("Enter backend token."))
        } catch {
            XCTFail("Expected UsageProviderError.invalidConfiguration, got \(error).")
        }
    }

    func testPairingPayloadParsesURLAndToken() throws {
        let payload = try BackendPairingPayload.parse(#"{"url":"http://192.168.3.115:8787","token":"dev-token"}"#)

        XCTAssertEqual(payload.url, "http://192.168.3.115:8787")
        XCTAssertEqual(payload.token, "dev-token")
    }

    func testPairingPayloadRejectsInvalidJSON() {
        XCTAssertThrowsError(try BackendPairingPayload.parse("not-json"))
        XCTAssertThrowsError(try BackendPairingPayload.parse(#"{"url":"http://192.168.3.115:8787","token":""}"#))
    }

    func testSnapshotCacheRecordsSuccessAndFailureMetadata() {
        var metadata = UsageSnapshotCacheMetadata()
        let cache = UsageSnapshotCache(
            loadSnapshot: { nil },
            saveSnapshot: { _ in },
            loadMetadata: { metadata },
            saveMetadata: { metadata = $0 }
        )
        let successDate = Date(timeIntervalSince1970: 1_803_000_000)
        let failureDate = Date(timeIntervalSince1970: 1_803_000_120)

        cache.recordSuccess(at: successDate)

        XCTAssertEqual(metadata.lastSuccessfulRefreshAt, successDate)
        XCTAssertNil(metadata.lastFailureMessage)

        cache.recordFailure("Backend unreachable", at: failureDate)

        XCTAssertEqual(metadata.lastSuccessfulRefreshAt, successDate)
        XCTAssertEqual(metadata.lastFailureAt, failureDate)
        XCTAssertEqual(metadata.lastFailureMessage, "Backend unreachable")
    }

    func testSnapshotCacheRecordMethodsUseAtomicMetadataUpdater() {
        var metadata = UsageSnapshotCacheMetadata()
        var updateCount = 0
        let queue = DispatchQueue(label: "QuotaPulseTests.metadata")
        let cache = UsageSnapshotCache(
            loadSnapshot: { nil },
            saveSnapshot: { _ in },
            loadMetadata: { metadata },
            saveMetadata: { metadata = $0 },
            updateMetadata: { update in
                queue.sync {
                    updateCount += 1
                    update(&metadata)
                }
            }
        )
        let successDate = Date(timeIntervalSince1970: 1_803_000_000)
        let failureDate = Date(timeIntervalSince1970: 1_803_000_120)

        cache.recordSuccess(at: successDate)
        cache.recordFailure("Backend unreachable", at: failureDate)

        XCTAssertEqual(updateCount, 2)
        XCTAssertEqual(metadata.lastSuccessfulRefreshAt, successDate)
        XCTAssertEqual(metadata.lastFailureAt, failureDate)
        XCTAssertEqual(metadata.lastFailureMessage, "Backend unreachable")
    }

    func testKeychainTokenStoreSavesLoadsAndClearsToken() {
        let store = KeychainTokenStore(service: "QuotaPulseTests.\(UUID().uuidString)")
        store.clearToken()

        store.saveToken(" secret-token ")

        XCTAssertEqual(store.loadToken(), "secret-token")

        store.clearToken()

        XCTAssertEqual(store.loadToken(), "")
    }

    private static var backendSnapshotJSON: Data {
        """
            {
              "provider": "codex",
              "remainingPercent": 0.96,
              "usedToday": null,
              "limitLabel": "Plus plan",
              "resetAt": "2026-06-19T08:24:00Z",
              "lastUpdatedAt": "2026-06-19T04:00:00Z",
              "accountSummary": {
                "accountLabel": "user@example.com",
                "planName": "Plus",
                "modelName": "Codex CLI",
                "warningMessage": null,
                "isStale": false
              },
              "limits": [
                {
                  "kind": "codexFiveHour",
                  "group": "codex",
                  "title": "5h limit",
                  "remainingPercent": 0.96,
                  "detail": "resets 16:24"
                },
                {
                  "kind": "codexWeekly",
                  "group": "codex",
                  "title": "Weekly limit",
                  "remainingPercent": 0.93,
                  "detail": "resets 12:26 on 25 Jun"
                },
                {
                  "kind": "sparkFiveHour",
                  "group": "modelSpecific",
                  "title": "Spark 5h",
                  "remainingPercent": 1.0,
                  "detail": "resets 17:14"
                },
                {
                  "kind": "sparkWeekly",
                  "group": "modelSpecific",
                  "title": "Spark Weekly",
                  "remainingPercent": 1.0,
                  "detail": "resets 12:14 on 26 Jun"
                }
              ],
              "trend": [
                {
                  "date": "2026-06-19",
                  "remainingPercent": 0.7
                }
              ],
              "usageSummary": {
                "lifetimeTokens": 1493011337,
                "peakDailyTokens": 170203094,
                "currentStreakDays": 2,
                "longestStreakDays": 13
              },
              "usageBars": [
                {
                  "date": "2026-06-18",
                  "totalTokens": 89873664,
                  "segments": [
                    {
                      "kind": "total",
                      "label": "Total",
                      "tokens": 89873664
                    }
                  ]
                },
                {
                  "date": "2026-06-19",
                  "totalTokens": 47949770,
                  "segments": [
                    {
                      "kind": "cli",
                      "label": "CLI",
                      "tokens": 39000000
                    },
                    {
                      "kind": "uncategorized",
                      "label": "Uncategorized",
                      "tokens": 8949770
                    }
                  ]
                }
              ],
              "isAvailable": true
            }
            """.data(using: .utf8)!
    }

    private static func makeSnapshot(lastUpdatedAt: Date, remainingPercent: Double) -> UsageSnapshot {
        UsageSnapshot(
            provider: .codex,
            remainingPercent: remainingPercent,
            usedToday: 78,
            limitLabel: "Test plan",
            resetAt: lastUpdatedAt,
            lastUpdatedAt: lastUpdatedAt,
            accountSummary: UsageAccountSummary(
                accountLabel: "test@example.com",
                planName: "Plus",
                modelName: "Codex CLI",
                warningMessage: nil,
                isStale: false
            ),
            limits: [
                UsageLimitBucket(
                    kind: .codexFiveHour,
                    group: .codex,
                    title: "5h limit",
                    remainingPercent: remainingPercent,
                    detail: "resets 16:24"
                )
            ],
            trend: [
                UsageTrendPoint(date: lastUpdatedAt, remainingPercent: remainingPercent)
            ],
            usageSummary: nil,
            usageBars: [],
            isAvailable: true
        )
    }
}

private struct StubUsageProvider: UsageProvider {
    let kind: UsageProviderKind = .codex
    let result: Result<UsageSnapshot, UsageProviderError>

    func fetchUsage() async throws -> UsageSnapshot {
        try result.get()
    }
}

@MainActor
private final class CountingUsageProvider: UsageProvider {
    let kind: UsageProviderKind = .codex
    private(set) var callCount = 0

    func fetchUsage() async throws -> UsageSnapshot {
        callCount += 1
        return UsageSnapshot(
            provider: .codex,
            remainingPercent: 0.5,
            usedToday: nil,
            limitLabel: "Test plan",
            resetAt: nil,
            lastUpdatedAt: Date(timeIntervalSince1970: 1_803_000_000),
            accountSummary: nil,
            limits: [],
            trend: [],
            usageSummary: nil,
            usageBars: [],
            isAvailable: true
        )
    }
}

private func makeStubbedSession() -> URLSession {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.protocolClasses = [URLProtocolStub.self]
    return URLSession(configuration: configuration)
}

private final class URLProtocolStub: URLProtocol {
    static var handler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool {
        true
    }

    override class func canonicalRequest(for request: URLRequest) -> URLRequest {
        request
    }

    override func startLoading() {
        guard let handler = Self.handler else {
            client?.urlProtocol(self, didFailWithError: UsageProviderError.offline)
            return
        }

        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}
