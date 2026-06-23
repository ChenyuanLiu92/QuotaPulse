//
//  QuotaPulseBackgroundCoordinator.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import Foundation
import WatchKit
#if canImport(WidgetKit)
import WidgetKit
#endif

final class QuotaPulseBackgroundCoordinator: NSObject, WKApplicationDelegate {
    private let cache = UsageSnapshotCache.shared
    private let provider = WatchSyncedUsageProvider()
    private let notifier = QuotaPulseQuotaNotifier.shared

    func applicationDidFinishLaunching() {
        requestNotificationAuthorization()
        scheduleBackgroundRefresh()
    }

    func applicationDidEnterBackground() {
        scheduleBackgroundRefresh()
    }

    func handle(_ backgroundTasks: Set<WKRefreshBackgroundTask>) {
        for task in backgroundTasks {
            switch task {
            case let refreshTask as WKApplicationRefreshBackgroundTask:
                Task {
                    await refreshInBackground()
                    scheduleBackgroundRefresh()
                    refreshTask.setTaskCompletedWithSnapshot(false)
                }
            default:
                task.setTaskCompletedWithSnapshot(false)
            }
        }
    }

    private func refreshInBackground() async {
        do {
            let snapshot = try await provider.fetchUsage()
            cache.saveCodexSnapshot(snapshot)
            cache.recordSuccess(at: snapshot.lastUpdatedAt ?? Date())
            await notifier.notifyIfNeeded(for: snapshot)
#if canImport(WidgetKit)
            DispatchQueue.main.async {
                WidgetCenter.shared.reloadAllTimelines()
            }
#endif
        } catch let error as UsageProviderError {
            cache.recordFailure(error.userMessage)
        } catch {
            cache.recordFailure(String(localized: "Unexpected refresh error."))
            // Background refresh is best-effort; the foreground UI reports actionable errors.
        }
    }

    private func scheduleBackgroundRefresh() {
        let nextRefreshDate = Date(timeIntervalSinceNow: 30 * 60)
        WKApplication.shared().scheduleBackgroundRefresh(withPreferredDate: nextRefreshDate, userInfo: nil) { error in
            if let error {
                NSLog("QuotaPulse background refresh scheduling failed: \(error.localizedDescription)")
            }
        }
    }

    private func requestNotificationAuthorization() {
        notifier.requestAuthorizationIfNeeded()
    }
}
