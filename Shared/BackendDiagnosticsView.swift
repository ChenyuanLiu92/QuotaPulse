//
//  BackendDiagnosticsView.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import SwiftUI
import UserNotifications

struct BackendDiagnosticsView: View {
    @State private var connectionState: BackendConnectionTestState = .idle
    @State private var notificationStatus = "Unknown"
    @State private var cachedSnapshot = UsageSnapshotCache.shared.loadCodexSnapshot()
    @State private var cacheMetadata = UsageSnapshotCache.shared.loadMetadata()
    @State private var healthStatus: BackendHealthStatus?
    @State private var healthError: String?

    private let tester = BackendConnectionTester()
    private let healthClient = BackendHealthClient()

    var body: some View {
        Form {
            Section("Connection") {
                diagnosticRow("URL", CodexBackendConfig.baseURLString)
                diagnosticRow("Token", CodexBackendConfig.bearerToken.isEmpty ? "Missing" : "Set")

                Button {
                    runConnectionTest()
                } label: {
                    Label(connectionState.isTesting ? "Testing" : "Run Test", systemImage: "antenna.radiowaves.left.and.right")
                }
                .disabled(connectionState.isTesting)

                if let message = connectionState.message {
                    Text(message)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(connectionColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Section("Backend Status") {
                diagnosticRow("Version", healthStatus?.version ?? "--")
                diagnosticRow("Watch URL", healthStatus?.watchURL ?? "--")
                diagnosticRow("Codex CLI", healthStatus?.codexAvailable == true ? "Found" : "Missing")
                diagnosticRow("Codex Path", healthStatus?.codexPath ?? "--")
                diagnosticRow("History", healthStatus?.historyPath ?? "--")
                if let healthError {
                    Text(healthError)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Section("Cache") {
                diagnosticRow("App Group", UsageSnapshotCache.isAppGroupAvailable ? "Available" : "Fallback")
                diagnosticRow("Snapshot", cachedSnapshot == nil ? "Empty" : "Saved")
                diagnosticRow("Updated", cachedSnapshot?.lastUpdatedAt.map {
                    diagnosticsRelativeFormatter.localizedString(for: $0, relativeTo: Date())
                } ?? "--")
                diagnosticRow("Lowest", cachedSnapshot?.lowestRemainingPercent.map(percentLabel) ?? "--")
                diagnosticRow("Last Success", cacheMetadata.lastSuccessfulRefreshAt.map {
                    diagnosticsRelativeFormatter.localizedString(for: $0, relativeTo: Date())
                } ?? "--")
                diagnosticRow("Last Failure", cacheMetadata.lastFailureMessage ?? "--")
            }

            Section("Notifications") {
                diagnosticRow("Permission", notificationStatus)
                diagnosticRow("Enabled", NotificationSettings.notificationsEnabled ? "On" : "Off")
                diagnosticRow("Low", percentLabel(NotificationSettings.lowThreshold))
                diagnosticRow("Critical", percentLabel(NotificationSettings.criticalThreshold))
            }
        }
        .navigationTitle("Diagnostics")
        .task {
            await loadBackendHealth()
            await loadNotificationStatus()
        }
    }

    private var connectionColor: Color {
        switch connectionState {
        case .success:
            .green
        case .failure:
            .orange
        case .idle, .testing:
            .secondary
        }
    }

    private func diagnosticRow(_ title: String, _ value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(.secondary)
            Spacer(minLength: 6)
            Text(value)
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .font(.caption)
    }

    private func runConnectionTest() {
        connectionState = .testing
        Task {
            let result = await tester.test(
                baseURLString: CodexBackendConfig.baseURLString,
                bearerToken: CodexBackendConfig.bearerToken
            )
            await MainActor.run {
                connectionState = result
                cachedSnapshot = UsageSnapshotCache.shared.loadCodexSnapshot()
                cacheMetadata = UsageSnapshotCache.shared.loadMetadata()
            }
        }
    }

    private func loadBackendHealth() async {
        do {
            let health = try await healthClient.fetchDiagnostics(
                baseURLString: CodexBackendConfig.baseURLString,
                bearerToken: CodexBackendConfig.bearerToken
            )
            await MainActor.run {
                healthStatus = health
                healthError = nil
            }
        } catch let error as UsageProviderError {
            await MainActor.run {
                healthStatus = nil
                healthError = error.userMessage
            }
        } catch {
            await MainActor.run {
                healthStatus = nil
                healthError = String(localized: "Backend health response is invalid.")
            }
        }
    }

    private func loadNotificationStatus() async {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        await MainActor.run {
            switch settings.authorizationStatus {
            case .authorized:
                notificationStatus = "Authorized"
            case .denied:
                notificationStatus = "Denied"
            case .notDetermined:
                notificationStatus = "Not asked"
            case .provisional:
                notificationStatus = "Provisional"
            case .ephemeral:
                notificationStatus = "Ephemeral"
            @unknown default:
                notificationStatus = "Unknown"
            }
        }
    }

    private func percentLabel(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }
}

private let diagnosticsRelativeFormatter: RelativeDateTimeFormatter = {
    let formatter = RelativeDateTimeFormatter()
    formatter.unitsStyle = .short
    return formatter
}()
