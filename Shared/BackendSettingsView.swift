//
//  BackendSettingsView.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import SwiftUI

struct BackendSettingsView: View {
    @AppStorage(CodexBackendConfig.backendURLKey) private var backendURLString = CodexBackendConfig.defaultBaseURLString
    @AppStorage(NotificationSettings.notificationsEnabledKey) private var notificationsEnabled = NotificationSettings.defaultNotificationsEnabled
    @AppStorage(NotificationSettings.lowThresholdKey) private var lowThreshold = NotificationSettings.defaultLowThreshold
    @AppStorage(NotificationSettings.criticalThresholdKey) private var criticalThreshold = NotificationSettings.defaultCriticalThreshold
    @AppStorage("hasCompletedSetupGuide") private var hasCompletedSetupGuide = false
    @State private var bearerToken = CodexBackendConfig.bearerToken
    @State private var testState: BackendConnectionTestState = .idle
    @State private var pairingPayloadString = ""
    @State private var pairingMessage: String?
    @State private var pairingSucceeded = false

    private let connectionTester = BackendConnectionTester()

    var body: some View {
        Form {
            Section("Backend") {
                TextField("URL", text: $backendURLString)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)

                SecureField("Token", text: $bearerToken)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)

                Button {
                    testConnection()
                } label: {
                    Label(testState.isTesting ? "Testing" : "Test Connection", systemImage: "antenna.radiowaves.left.and.right")
                }
                .disabled(testState.isTesting)

                if let message = testState.message {
                    Text(message)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(testMessageColor)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Section("Pairing") {
                TextField("Pairing JSON", text: $pairingPayloadString)
                    .textInputAutocapitalization(.never)
                    .disableAutocorrection(true)

                Button {
                    applyPairingPayload()
                } label: {
                    Label("Apply Pairing", systemImage: "link.badge.plus")
                }
                .disabled(pairingPayloadString.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)

                if let pairingMessage {
                    Text(pairingMessage)
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(pairingSucceeded ? .green : .orange)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }

            Section("Notifications") {
                Toggle("Low quota alerts", isOn: $notificationsEnabled)

                ThresholdRow(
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

                ThresholdRow(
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

            Section("Diagnostics") {
                NavigationLink {
                    BackendDiagnosticsView()
                } label: {
                    Label("Open Diagnostics", systemImage: "stethoscope")
                }

                Button("Show Setup Guide") {
                    hasCompletedSetupGuide = false
                }
            }

            Button("Restore Defaults") {
                backendURLString = CodexBackendConfig.defaultBaseURLString
                bearerToken = CodexBackendConfig.defaultBearerToken
                CodexBackendConfig.tokenStore.clearToken()
                notificationsEnabled = NotificationSettings.defaultNotificationsEnabled
                lowThreshold = NotificationSettings.defaultLowThreshold
                criticalThreshold = NotificationSettings.defaultCriticalThreshold
                testState = .idle
                pairingPayloadString = ""
                pairingMessage = nil
                pairingSucceeded = false
            }
        }
        .navigationTitle("Backend")
        .onAppear {
            bearerToken = CodexBackendConfig.bearerToken
        }
        .onChange(of: backendURLString) { _, _ in testState = .idle }
        .onChange(of: bearerToken) { _, value in
            CodexBackendConfig.tokenStore.saveToken(value)
            testState = .idle
        }
        .onChange(of: lowThreshold) { _, value in
            if criticalThreshold > value {
                criticalThreshold = value
            }
        }
        .onChange(of: criticalThreshold) { _, value in
            if value > lowThreshold {
                lowThreshold = value
            }
        }
    }

    private var testMessageColor: Color {
        switch testState {
        case .success:
            .green
        case .failure:
            .orange
        case .idle, .testing:
            .secondary
        }
    }

    private func testConnection() {
        testState = .testing
        let url = backendURLString
        let token = bearerToken
        Task {
            let result = await connectionTester.test(baseURLString: url, bearerToken: token)
            await MainActor.run {
                testState = result
            }
        }
    }

    private func applyPairingPayload() {
        do {
            let payload = try BackendPairingPayload.parse(pairingPayloadString)
            backendURLString = payload.url
            bearerToken = payload.token
            CodexBackendConfig.tokenStore.saveToken(payload.token)
            pairingPayloadString = ""
            pairingMessage = String(localized: "Pairing applied.")
            pairingSucceeded = true
            testConnection()
        } catch {
            pairingMessage = String(localized: "Pairing JSON is invalid.")
            pairingSucceeded = false
        }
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

private struct ThresholdRow: View {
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
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(value)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }

            Spacer(minLength: 4)

            HStack(spacing: 8) {
                thresholdButton(
                    systemImage: "minus",
                    accessibilityLabel: decreaseAccessibilityLabel,
                    action: decrease
                )
                    .disabled(!canDecrease)
                thresholdButton(
                    systemImage: "plus",
                    accessibilityLabel: increaseAccessibilityLabel,
                    action: increase
                )
                    .disabled(!canIncrease)
            }
        }
        .frame(minHeight: 44)
        .opacity(isEnabled ? 1 : 0.45)
    }

    @Environment(\.isEnabled) private var isEnabled

    private func thresholdButton(
        systemImage: String,
        accessibilityLabel: LocalizedStringKey,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.caption.weight(.bold))
                .frame(width: 26, height: 26)
                .background(.quaternary, in: Circle())
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }
}

#Preview {
    NavigationStack {
        BackendSettingsView()
    }
}
