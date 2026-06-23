//
//  QuotaPulseQuotaNotifier.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import Foundation
import UserNotifications

struct QuotaPulseQuotaNotifier {
    static let shared = QuotaPulseQuotaNotifier()

    private let notificationCenter: UNUserNotificationCenter
    private let defaults: UserDefaults
    private let cooldown: TimeInterval

    init(
        notificationCenter: UNUserNotificationCenter = .current(),
        defaults: UserDefaults = .standard,
        cooldown: TimeInterval = 6 * 60 * 60
    ) {
        self.notificationCenter = notificationCenter
        self.defaults = defaults
        self.cooldown = cooldown
    }

    func requestAuthorizationIfNeeded() {
        guard NotificationSettings.notificationsEnabled else {
            return
        }
        notificationCenter.requestAuthorization(options: [.alert, .sound]) { _, _ in }
    }

    func notifyIfNeeded(for snapshot: UsageSnapshot, now: Date = Date()) async {
        guard NotificationSettings.notificationsEnabled,
              let remaining = snapshot.lowestRemainingPercent else {
            return
        }

        let criticalSentKey = "codexCriticalNotificationSent"
        let lowSentKey = "codexLowNotificationSent"
        let criticalSentAtKey = "codexCriticalNotificationSentAt"
        let lowSentAtKey = "codexLowNotificationSentAt"
        let lowThreshold = NotificationSettings.lowThreshold
        let criticalThreshold = NotificationSettings.criticalThreshold

        if remaining > lowThreshold {
            defaults.set(false, forKey: criticalSentKey)
            defaults.set(false, forKey: lowSentKey)
            defaults.removeObject(forKey: criticalSentAtKey)
            defaults.removeObject(forKey: lowSentAtKey)
            return
        }

        if remaining <= criticalThreshold {
            guard shouldSend(sentKey: criticalSentKey, sentAtKey: criticalSentAtKey, now: now) else { return }
            await sendNotification(
                identifier: "codex-critical-quota",
                title: String(localized: "Codex quota critical"),
                body: String(format: String(localized: "%@ remaining"), percentLabel(remaining))
            )
            defaults.set(true, forKey: criticalSentKey)
            defaults.set(now, forKey: criticalSentAtKey)
            defaults.set(true, forKey: lowSentKey)
            defaults.set(now, forKey: lowSentAtKey)
            return
        }

        guard shouldSend(sentKey: lowSentKey, sentAtKey: lowSentAtKey, now: now) else { return }
        await sendNotification(
            identifier: "codex-low-quota",
            title: String(localized: "Codex quota low"),
            body: String(format: String(localized: "%@ remaining"), percentLabel(remaining))
        )
        defaults.set(true, forKey: lowSentKey)
        defaults.set(now, forKey: lowSentAtKey)
    }

    private func shouldSend(sentKey: String, sentAtKey: String, now: Date) -> Bool {
        guard defaults.bool(forKey: sentKey) else {
            return true
        }
        guard let sentAt = defaults.object(forKey: sentAtKey) as? Date else {
            return false
        }
        return now.timeIntervalSince(sentAt) >= cooldown
    }

    private func sendNotification(identifier: String, title: String, body: String) async {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default

        let request = UNNotificationRequest(identifier: identifier, content: content, trigger: nil)
        try? await notificationCenter.add(request)
    }

    private func percentLabel(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }
}
