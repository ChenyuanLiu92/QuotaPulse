//
//  UsageDashboardViewModel.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/19.
//

import Combine
import Foundation
#if canImport(WidgetKit)
import WidgetKit
#endif

@MainActor
final class UsageDashboardViewModel: ObservableObject {
    @Published private(set) var snapshots: [UsageSnapshot]
    @Published private(set) var refreshState: RefreshState = .idle
    @Published private(set) var isShowingStaleData: Bool
    @Published private(set) var cacheMetadata: UsageSnapshotCacheMetadata

    private let codexProvider: UsageProvider
    private let snapshotCache: UsageSnapshotCache
    private let notifier: QuotaPulseQuotaNotifier
    private var hasAttemptedInitialRefresh = false

    convenience init() {
#if os(watchOS)
        self.init(codexProvider: WatchSyncedUsageProvider())
#else
        self.init(codexProvider: NetworkCodexUsageProvider())
#endif
    }

    init(
        codexProvider: UsageProvider,
        snapshotCache: UsageSnapshotCache = .shared,
        notifier: QuotaPulseQuotaNotifier = .shared
    ) {
        self.codexProvider = codexProvider
        self.snapshotCache = snapshotCache
        self.notifier = notifier
        self.cacheMetadata = snapshotCache.loadMetadata()

        if let cachedSnapshot = snapshotCache.loadCodexSnapshot() {
            self.snapshots = [cachedSnapshot]
            self.isShowingStaleData = true
        } else {
            self.snapshots = []
            self.isShowingStaleData = false
        }
    }

    var codexSnapshot: UsageSnapshot? {
        snapshots.first { $0.provider == .codex }
    }

    func refreshCodexUsage() async {
        guard !refreshState.isRefreshing else {
            return
        }

        refreshState = .refreshing

        do {
            let snapshot = try await codexProvider.fetchUsage()
            replaceSnapshot(snapshot)
            snapshotCache.saveCodexSnapshot(snapshot)
            snapshotCache.recordSuccess(at: snapshot.lastUpdatedAt ?? Date())
            cacheMetadata = snapshotCache.loadMetadata()
            isShowingStaleData = false
            refreshState = .success(Date())
#if os(iOS)
            PhoneWatchSyncService.shared.sendSnapshotToWatch(snapshot, metadata: cacheMetadata)
#endif
            await notifier.notifyIfNeeded(for: snapshot)
#if canImport(WidgetKit)
            WidgetCenter.shared.reloadAllTimelines()
#endif
        } catch let error as UsageProviderError {
            snapshotCache.recordFailure(error.userMessage)
            cacheMetadata = snapshotCache.loadMetadata()
            if codexSnapshot != nil {
                isShowingStaleData = true
            }
            refreshState = .failed(error.userMessage)
        } catch {
            let message = String(localized: "Unexpected refresh error.")
            snapshotCache.recordFailure(message)
            cacheMetadata = snapshotCache.loadMetadata()
            if codexSnapshot != nil {
                isShowingStaleData = true
            }
            refreshState = .failed(message)
        }
    }

    func refreshCodexUsageIfNeeded() async {
        guard !hasAttemptedInitialRefresh else {
            return
        }

        hasAttemptedInitialRefresh = true
        await refreshCodexUsage()
    }

    func resetRefreshState() {
        refreshState = .idle
    }

    private func replaceSnapshot(_ snapshot: UsageSnapshot) {
        if let index = snapshots.firstIndex(where: { $0.provider == snapshot.provider }) {
            snapshots[index] = snapshot
        } else {
            snapshots.append(snapshot)
        }
    }

}
