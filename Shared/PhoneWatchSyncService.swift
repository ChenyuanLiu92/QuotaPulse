//
//  PhoneWatchSyncService.swift
//  QuotaPulse
//
//  Created by Codex on 2026/6/22.
//

import Foundation
#if canImport(WatchConnectivity)
import WatchConnectivity
#endif
#if canImport(WidgetKit)
import WidgetKit
#endif

struct PhoneWatchSnapshotPayload: Codable, Equatable {
    let schemaVersion: Int
    let snapshot: UsageSnapshot
    let metadata: UsageSnapshotCacheMetadata
    let sentAt: Date

    init(snapshot: UsageSnapshot, metadata: UsageSnapshotCacheMetadata, sentAt: Date = Date()) {
        self.schemaVersion = 1
        self.snapshot = snapshot
        self.metadata = metadata
        self.sentAt = sentAt
    }
}

#if canImport(WatchConnectivity)
final class PhoneWatchSyncService: NSObject, WCSessionDelegate {
    static let shared = PhoneWatchSyncService()

    private let cache: UsageSnapshotCache
    private var activationRequested = false
    private var activationFailureMessage: String?
    private var activationWaiters: [UUID: CheckedContinuation<Void, Error>] = [:]
    private let stateQueue = DispatchQueue(label: "quotapulse.phone-watch-sync.state")

    init(cache: UsageSnapshotCache = .shared) {
        self.cache = cache
        super.init()
    }

    func activate() {
        guard WCSession.isSupported() else {
            return
        }
        let shouldActivate = stateQueue.sync { () -> Bool in
            guard !activationRequested else {
                return false
            }
            activationRequested = true
            activationFailureMessage = nil
            return true
        }
        guard shouldActivate else { return }
        WCSession.default.delegate = self
        WCSession.default.activate()
    }

    private func ensureActivated() async throws {
        guard WCSession.isSupported() else {
            throw UsageProviderError.transport(String(localized: "iPhone sync is unavailable."))
        }
        if WCSession.default.activationState == .activated {
            return
        }

        activate()

        if WCSession.default.activationState == .activated {
            return
        }

        try await withCheckedThrowingContinuation { continuation in
            let waiterID = UUID()
            var shouldScheduleTimeout = false
            var immediateResult: Result<Void, Error>?
            stateQueue.sync {
                if WCSession.default.activationState == .activated {
                    immediateResult = .success(())
                } else if let activationFailureMessage {
                    immediateResult = .failure(UsageProviderError.transport(activationFailureMessage))
                } else {
                    activationWaiters[waiterID] = continuation
                    shouldScheduleTimeout = true
                }
            }

            if let immediateResult {
                continuation.resume(with: immediateResult)
            } else if shouldScheduleTimeout {
                stateQueue.asyncAfter(deadline: .now() + 8) { [weak self] in
                    guard let waiter = self?.activationWaiters.removeValue(forKey: waiterID) else {
                        return
                    }
                    let message = String(localized: "Open the iPhone app to sync quota.")
                    self?.activationRequested = false
                    self?.activationFailureMessage = message
                    waiter.resume(throwing: UsageProviderError.transport(message))
                }
            }
        }
    }

    func sendSnapshotToWatch(_ snapshot: UsageSnapshot, metadata: UsageSnapshotCacheMetadata) {
        guard WCSession.isSupported() else {
            return
        }
        activate()

        let payload = PhoneWatchSnapshotPayload(snapshot: snapshot, metadata: metadata)
        guard let data = try? JSONEncoder().encode(payload) else {
            return
        }

        let message: [String: Any] = [
            "type": "snapshot",
            "payload": data
        ]

        WCSession.default.transferUserInfo(message)

        if WCSession.default.isReachable {
            WCSession.default.sendMessage(message, replyHandler: nil, errorHandler: nil)
        }
    }

    #if os(watchOS)
    func requestLatestSnapshotFromPhone() async throws -> UsageSnapshot {
        guard WCSession.isSupported() else {
            throw UsageProviderError.transport(String(localized: "iPhone sync is unavailable."))
        }
        try await ensureActivated()

        return try await withCheckedThrowingContinuation { continuation in
            WCSession.default.sendMessage(
                ["type": "requestSnapshot"],
                replyHandler: { [weak self] reply in
                    do {
                        guard let data = reply["payload"] as? Data else {
                            throw UsageProviderError.transport(String(localized: "No quota data from iPhone yet."))
                        }
                        let payload = try JSONDecoder().decode(PhoneWatchSnapshotPayload.self, from: data)
                        self?.save(payload)
                        continuation.resume(returning: payload.snapshot)
                    } catch let error as UsageProviderError {
                        continuation.resume(throwing: error)
                    } catch {
                        continuation.resume(throwing: UsageProviderError.invalidResponse)
                    }
                },
                errorHandler: { _ in
                    continuation.resume(throwing: UsageProviderError.transport(String(localized: "Open the iPhone app to sync quota.")))
                }
            )
        }
    }
    #endif

    func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        guard message["type"] as? String == "requestSnapshot" else {
            replyHandler([:])
            return
        }

        guard let snapshot = cache.loadCodexSnapshot() else {
            replyHandler(["status": "empty"])
            return
        }

        let payload = PhoneWatchSnapshotPayload(snapshot: snapshot, metadata: cache.loadMetadata())
        guard let data = try? JSONEncoder().encode(payload) else {
            replyHandler(["status": "invalid"])
            return
        }

        replyHandler(["status": "ok", "payload": data])
    }

    func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {
        handle(message)
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        handle(userInfo)
    }

    private func handle(_ message: [String: Any]) {
        guard message["type"] as? String == "snapshot",
              let data = message["payload"] as? Data,
              let payload = try? JSONDecoder().decode(PhoneWatchSnapshotPayload.self, from: data) else {
            return
        }
        save(payload)
    }

    private func save(_ payload: PhoneWatchSnapshotPayload) {
        cache.saveCodexSnapshot(payload.snapshot)
        if let lastSuccess = payload.metadata.lastSuccessfulRefreshAt {
            cache.recordSuccess(at: lastSuccess)
        }
        if let failure = payload.metadata.lastFailureMessage {
            cache.recordFailure(failure, at: payload.metadata.lastFailureAt ?? payload.sentAt)
        }
#if canImport(WidgetKit)
        DispatchQueue.main.async {
            WidgetCenter.shared.reloadAllTimelines()
        }
#endif
    }

    func session(
        _ session: WCSession,
        activationDidCompleteWith activationState: WCSessionActivationState,
        error: Error?
    ) {
        let failureMessage: String?
        if activationState == .activated {
            failureMessage = nil
        } else if let error {
            failureMessage = error.localizedDescription
        } else {
            failureMessage = String(localized: "Open the iPhone app to sync quota.")
        }
        let result: Result<Void, Error>
        if let failureMessage {
            result = .failure(UsageProviderError.transport(failureMessage))
        } else {
            result = .success(())
        }

        let waiters = stateQueue.sync { () -> [CheckedContinuation<Void, Error>] in
            if let failureMessage {
                activationFailureMessage = failureMessage
                activationRequested = false
            } else {
                activationFailureMessage = nil
            }
            let waiters = Array(activationWaiters.values)
            activationWaiters.removeAll()
            return waiters
        }

        for waiter in waiters {
            waiter.resume(with: result)
        }
    }

    #if os(iOS)
    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }
    #endif
}
#else
final class PhoneWatchSyncService {
    static let shared = PhoneWatchSyncService()
    func activate() {}
    func sendSnapshotToWatch(_ snapshot: UsageSnapshot, metadata: UsageSnapshotCacheMetadata) {}
}
#endif

struct WatchSyncedUsageProvider: UsageProvider {
    let kind: UsageProviderKind = .codex

    func fetchUsage() async throws -> UsageSnapshot {
#if os(watchOS) && canImport(WatchConnectivity)
        return try await PhoneWatchSyncService.shared.requestLatestSnapshotFromPhone()
#else
        guard let snapshot = UsageSnapshotCache.shared.loadCodexSnapshot() else {
            throw UsageProviderError.transport(String(localized: "No synced quota data yet."))
        }
        return snapshot
#endif
    }
}
