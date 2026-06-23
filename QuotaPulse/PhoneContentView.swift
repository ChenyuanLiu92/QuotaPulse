//
//  PhoneContentView.swift
//  QuotaPulse
//
//  Created by Codex on 2026/6/22.
//

import SwiftUI

struct PhoneContentView: View {
    @StateObject private var viewModel = UsageDashboardViewModel()
    @AppStorage("hasCompletedSetupGuide") private var hasCompletedSetupGuide = false

    var body: some View {
        NavigationStack {
            Group {
                if hasCompletedSetupGuide {
                    dashboard
                } else {
                    SetupGuideView {
                        hasCompletedSetupGuide = true
                    }
                }
            }
            .navigationTitle("QuotaPulse")
            .toolbar {
                if hasCompletedSetupGuide {
                    ToolbarItem(placement: .topBarTrailing) {
                        NavigationLink {
                            BackendSettingsView()
                        } label: {
                            Image(systemName: "gearshape.fill")
                        }
                        .accessibilityLabel("Backend settings")
                    }
                }
            }
        }
        .task {
            if hasCompletedSetupGuide {
                await viewModel.refreshCodexUsageIfNeeded()
            }
        }
    }

    private var dashboard: some View {
        GeometryReader { geometry in
            let width = geometry.size.width

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    if let snapshot = viewModel.codexSnapshot {
                        NavigationLink {
                            ProviderDetailView(
                                snapshot: snapshot,
                                refreshState: viewModel.refreshState,
                                refreshAction: refresh
                            )
                        } label: {
                            PhoneCodexOverviewCard(snapshot: snapshot)
                        }
                        .buttonStyle(.plain)

                        UsageLimitSectionView(title: String(localized: "Limits"), buckets: snapshot.visibleQuotaLimits)

                        if viewModel.isShowingStaleData {
                            WarningBannerView(message: staleMessage)
                        }

                        if let warningMessage = snapshot.accountSummary?.warningMessage,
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
                            .frame(maxWidth: .infinity, minHeight: 48)
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.refreshState.isRefreshing)

                    if let snapshot = viewModel.codexSnapshot,
                       !snapshot.usageBars.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Usage")
                                .font(.headline)
                            TokenUsageChartView(
                                bars: Array(snapshot.usageBars.suffix(AdaptivePhoneLayout.visibleUsageBarCount(for: width))),
                                summary: snapshot.usageSummary
                            )
                        }
                    }
                }
                .frame(width: AdaptivePhoneLayout.contentWidth(for: width), alignment: .leading)
                .padding(.horizontal, AdaptivePhoneLayout.horizontalPadding(for: width))
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .center)
            }
            .refreshable {
                await viewModel.refreshCodexUsage()
            }
        }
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
}

private struct PhoneCodexOverviewCard: View {
    let snapshot: UsageSnapshot
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ProviderIcon(kind: snapshot.provider, health: snapshot.health)
                    .frame(width: 44, height: 44)

                VStack(alignment: .leading, spacing: 3) {
                    Text("OpenAI Codex")
                        .font(.title3.weight(.semibold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                    Text(snapshot.accountSummary?.accountLabel ?? snapshot.limitLabel)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .truncationMode(.middle)
                }
                .layoutPriority(1)

                Spacer(minLength: 8)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.tertiary)
            }

            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    remainingPercentText
                    remainingLabelText
                }

                VStack(alignment: .leading, spacing: 2) {
                    remainingPercentText
                    remainingLabelText
                }
            }

            Text(snapshot.accountSummary?.modelName ?? snapshot.provider.shortDescription)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .truncationMode(.middle)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .combine)
    }

    private var percentFontSize: CGFloat {
        dynamicTypeSize.isAccessibilitySize ? 34 : 44
    }

    private var remainingPercentText: some View {
        Text(snapshot.remainingPercentLabel)
            .font(.system(size: percentFontSize, weight: .bold, design: .rounded))
            .monospacedDigit()
            .foregroundStyle(healthColor(snapshot.health))
            .lineLimit(1)
            .minimumScaleFactor(0.65)
    }

    private var remainingLabelText: some View {
        Text("left")
            .font(.headline)
            .foregroundStyle(.secondary)
            .lineLimit(1)
    }
}

private extension UsageSnapshot {
    var visibleQuotaLimits: [UsageLimitBucket] {
        limits.filter { $0.kind != .contextWindow }
    }
}

#Preview {
    PhoneContentView()
}
