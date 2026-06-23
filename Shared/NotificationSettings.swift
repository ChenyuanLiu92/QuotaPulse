//
//  NotificationSettings.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import Foundation

enum NotificationSettings {
    static let notificationsEnabledKey = "codexNotificationsEnabled"
    static let lowThresholdKey = "codexLowThreshold"
    static let criticalThresholdKey = "codexCriticalThreshold"

    static let defaultNotificationsEnabled = true
    static let defaultLowThreshold = 0.35
    static let defaultCriticalThreshold = 0.15

    static var notificationsEnabled: Bool {
        if UserDefaults.standard.object(forKey: notificationsEnabledKey) == nil {
            return defaultNotificationsEnabled
        }
        return UserDefaults.standard.bool(forKey: notificationsEnabledKey)
    }

    static var lowThreshold: Double {
        threshold(forKey: lowThresholdKey, fallback: defaultLowThreshold)
    }

    static var criticalThreshold: Double {
        min(threshold(forKey: criticalThresholdKey, fallback: defaultCriticalThreshold), lowThreshold)
    }

    static func resetDeliveryState() {
        UserDefaults.standard.set(false, forKey: "codexCriticalNotificationSent")
        UserDefaults.standard.set(false, forKey: "codexLowNotificationSent")
    }

    private static func threshold(forKey key: String, fallback: Double) -> Double {
        let value = UserDefaults.standard.double(forKey: key)
        guard value > 0 else {
            return fallback
        }
        return min(max(value, 0.01), 1.0)
    }
}
