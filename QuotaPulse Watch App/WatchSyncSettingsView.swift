//
//  WatchSyncSettingsView.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import SwiftUI

struct WatchSyncSettingsView: View {
    let refreshAction: () -> Void

    @State private var cachedSnapshot = UsageSnapshotCache.shared.loadCodexSnapshot()
    @State private var metadata = UsageSnapshotCache.shared.loadMetadata()

    var body: some View {
        Form {
            Section("iPhone Sync") {
                Label(syncStatus, systemImage: cachedSnapshot == nil ? "iphone.slash" : "iphone")

                if let lastSuccessfulRefreshAt = metadata.lastSuccessfulRefreshAt {
                    Text(String(format: String(localized: "Last synced %@"), watchSyncRelativeFormatter.localizedString(for: lastSuccessfulRefreshAt, relativeTo: Date())))
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                } else {
                    Text("No synced quota data yet.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }

                Button {
                    refreshAction()
                    reloadCacheState()
                } label: {
                    Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                }
            }

            Section("Notifications") {
                NavigationLink {
                    WatchNotificationSettingsView()
                } label: {
                    Label("Low quota alerts", systemImage: "bell.badge")
                }
            }

            Section("Diagnostics") {
                if let message = metadata.lastFailureMessage {
                    Text(message)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text("Open the iPhone app to configure backend URL and token.")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .navigationTitle("iPhone Sync")
        .onAppear(perform: reloadCacheState)
    }

    private var syncStatus: String {
        cachedSnapshot == nil ? String(localized: "Waiting for iPhone") : String(localized: "Synced from iPhone")
    }

    private func reloadCacheState() {
        cachedSnapshot = UsageSnapshotCache.shared.loadCodexSnapshot()
        metadata = UsageSnapshotCache.shared.loadMetadata()
    }
}

private struct WatchNotificationSettingsView: View {
    @AppStorage(NotificationSettings.notificationsEnabledKey) private var notificationsEnabled = NotificationSettings.defaultNotificationsEnabled
    @AppStorage(NotificationSettings.lowThresholdKey) private var lowThreshold = NotificationSettings.defaultLowThreshold
    @AppStorage(NotificationSettings.criticalThresholdKey) private var criticalThreshold = NotificationSettings.defaultCriticalThreshold

    var body: some View {
        Form {
            Toggle("Low quota alerts", isOn: $notificationsEnabled)

            WatchThresholdRow(
                title: "Low quota",
                value: percentLabel(lowThreshold),
                decreaseAccessibilityLabel: "Decrease low quota threshold",
                increaseAccessibilityLabel: "Increase low quota threshold",
                canDecrease: lowThreshold > 0.05,
                canIncrease: lowThreshold < 0.95,
                decrease: { adjustLowThreshold(by: -0.05) },
                increase: { adjustLowThreshold(by: 0.05) }
            )
            .disabled(!notificationsEnabled)

            WatchThresholdRow(
                title: "Critical quota",
                value: percentLabel(criticalThreshold),
                decreaseAccessibilityLabel: "Decrease critical quota threshold",
                increaseAccessibilityLabel: "Increase critical quota threshold",
                canDecrease: criticalThreshold > 0.05,
                canIncrease: criticalThreshold < min(0.90, lowThreshold),
                decrease: { adjustCriticalThreshold(by: -0.05) },
                increase: { adjustCriticalThreshold(by: 0.05) }
            )
            .disabled(!notificationsEnabled)

            Button("Reset Alert State") {
                NotificationSettings.resetDeliveryState()
            }
        }
        .navigationTitle("Notifications")
    }

    private func percentLabel(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }

    private func adjustLowThreshold(by delta: Double) {
        lowThreshold = steppedThreshold(lowThreshold + delta, minValue: 0.05, maxValue: 0.95)
        if criticalThreshold > lowThreshold {
            criticalThreshold = lowThreshold
        }
    }

    private func adjustCriticalThreshold(by delta: Double) {
        criticalThreshold = steppedThreshold(
            criticalThreshold + delta,
            minValue: 0.05,
            maxValue: min(0.90, lowThreshold)
        )
    }

    private func steppedThreshold(_ value: Double, minValue: Double, maxValue: Double) -> Double {
        let rounded = (value / 0.05).rounded() * 0.05
        return min(max(rounded, minValue), maxValue)
    }
}

private struct WatchThresholdRow: View {
    let title: LocalizedStringKey
    let value: String
    let decreaseAccessibilityLabel: LocalizedStringKey
    let increaseAccessibilityLabel: LocalizedStringKey
    let canDecrease: Bool
    let canIncrease: Bool
    let decrease: () -> Void
    let increase: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption)
                Text(value)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 4)

            thresholdButton(
                systemImage: "minus.circle.fill",
                accessibilityLabel: decreaseAccessibilityLabel,
                action: decrease
            )
            .disabled(!canDecrease)

            thresholdButton(
                systemImage: "plus.circle.fill",
                accessibilityLabel: increaseAccessibilityLabel,
                action: increase
            )
            .disabled(!canIncrease)
        }
        .frame(minHeight: 44)
    }

    private func thresholdButton(
        systemImage: String,
        accessibilityLabel: LocalizedStringKey,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.title3)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

private let watchSyncRelativeFormatter: RelativeDateTimeFormatter = {
    let formatter = RelativeDateTimeFormatter()
    formatter.unitsStyle = .short
    return formatter
}()

#Preview {
    NavigationStack {
        WatchSyncSettingsView {}
    }
}
