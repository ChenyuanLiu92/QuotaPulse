//
//  ContentView.swift
//  QuotaPulse Watch App
//
//  Created by David Liu on 2026/6/18.
//

import SwiftUI
import WatchKit

struct ContentView: View {
    @StateObject private var viewModel: UsageDashboardViewModel
    @AppStorage("hasCompletedSetupGuide") private var hasCompletedSetupGuide = false

    init() {
        _viewModel = StateObject(wrappedValue: UsageDashboardViewModel())
    }

    init(viewModel: UsageDashboardViewModel) {
        _viewModel = StateObject(wrappedValue: viewModel)
    }

    var body: some View {
        NavigationStack {
            if hasCompletedSetupGuide {
                ScrollView {
                    VStack(spacing: 12) {
                        topBar

                        if let codexSnapshot = viewModel.codexSnapshot {
                            VStack(spacing: 8) {
                                ForEach(codexSnapshot.visibleQuotaLimits) { bucket in
                                    UsageBarView(bucket: bucket)
                                }
                            }

                            if viewModel.isShowingStaleData {
                                WarningBannerView(message: staleMessage)
                            }

                            if let warningMessage = codexSnapshot.accountSummary?.warningMessage,
                               warningMessage.isEmpty == false {
                                WarningBannerView(message: warningMessage)
                            }
                        } else {
                            EmptyCodexStateView()
                        }

                        RefreshStatusView(
                            state: viewModel.refreshState,
                            lastUpdatedAt: viewModel.codexSnapshot?.lastUpdatedAt
                        )

                        Button {
                            refresh()
                        } label: {
                            Label(viewModel.refreshState.isRefreshing ? String(localized: "Refreshing") : String(localized: "Refresh"), systemImage: "arrow.clockwise")
                                .frame(maxWidth: .infinity, minHeight: 44)
                        }
                        .disabled(viewModel.refreshState.isRefreshing)
                        .accessibilityHint("Refreshes Codex usage")

                        if !connectedSecondaryProviders.isEmpty {
                            VStack(spacing: 8) {
                                ForEach(connectedSecondaryProviders) { snapshot in
                                    NavigationLink {
                                        ProviderDetailView(
                                            snapshot: snapshot,
                                            refreshState: viewModel.refreshState,
                                            refreshAction: refresh
                                        )
                                    } label: {
                                        ProviderCardView(snapshot: snapshot)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                    .padding(.top, 4)
                    .padding(.bottom, 8)
                }
            } else {
                WatchSetupGuideView {
                    hasCompletedSetupGuide = true
                }
            }
        }
        .task {
            if hasCompletedSetupGuide {
                await viewModel.refreshCodexUsageIfNeeded()
            }
        }
        .onChange(of: viewModel.refreshState) { _, state in
            playFeedback(for: state)
        }
    }

    private var topBar: some View {
        HStack(alignment: .center) {
            Text("QuotaPulse")
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Spacer()

            settingsButton
            accountButton
        }
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .center)
    }

    private var settingsButton: some View {
        NavigationLink {
            WatchSyncSettingsView(refreshAction: refresh)
        } label: {
            Image(systemName: "gearshape.fill")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 34, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("iPhone Sync")
    }

    @ViewBuilder
    private var accountButton: some View {
        if let codexSnapshot = viewModel.codexSnapshot {
            NavigationLink {
                ProviderDetailView(
                    snapshot: codexSnapshot,
                    refreshState: viewModel.refreshState,
                    refreshAction: refresh
                )
            } label: {
                Image(systemName: "person.crop.circle.fill")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(healthColor(codexSnapshot.health))
                    .frame(width: 22, height: 22)
                    .background(.black.opacity(0.35), in: Circle())
                    .frame(width: 44, height: 44, alignment: .trailing)
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Codex account")
            .accessibilityHint("Opens Codex quota details")
        } else {
            Image(systemName: "waveform.path.ecg")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.cyan)
                .frame(width: 44, height: 44, alignment: .trailing)
                .accessibilityHidden(true)
        }
    }

    private var connectedSecondaryProviders: [UsageSnapshot] {
        viewModel.snapshots.filter { $0.isAvailable && $0.provider != .codex }
    }

    private var staleMessage: String {
        if viewModel.cacheMetadata.isStale {
            return String(localized: "Saved data may be stale. Refresh to update.")
        }
        return String(localized: "Showing last saved data. Refresh to update.")
    }

    private func refresh() {
        Task {
            await viewModel.refreshCodexUsage()
        }
    }

    private func playFeedback(for state: RefreshState) {
        switch state {
        case .success:
            WKInterfaceDevice.current().play(.success)
        case .failed:
            WKInterfaceDevice.current().play(.failure)
        case .refreshing, .idle:
            break
        }
    }
}

private extension UsageSnapshot {
    var visibleQuotaLimits: [UsageLimitBucket] {
        limits.filter { $0.kind != .contextWindow }
    }
}

#Preview {
    ContentView()
}
