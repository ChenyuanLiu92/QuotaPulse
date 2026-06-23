//
//  ProviderDetailView.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/19.
//

import SwiftUI

struct ProviderDetailView: View {
    let snapshot: UsageSnapshot
    let refreshState: RefreshState
    let refreshAction: () -> Void

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width

            ScrollView {
                VStack(alignment: .leading, spacing: 8) {
                    detailContent(usageBarCount: visibleUsageBarCount(for: width))
                }
                .frame(width: contentWidth(for: width), alignment: .leading)
                .padding(.horizontal, horizontalPadding(for: width))
                .padding(.bottom, 8)
                .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .navigationTitle("Limits")
        .accessibilityElement(children: .contain)
    }

    @ViewBuilder
    private func detailContent(usageBarCount: Int) -> some View {
        Group {
            VStack(alignment: .leading, spacing: 8) {
                UsageLimitSectionView(title: nil, buckets: visibleQuotaLimits)

                Button {
                    refreshAction()
                } label: {
                    Label(refreshState.isRefreshing ? "Refreshing" : "Refresh", systemImage: "arrow.clockwise")
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .disabled(refreshState.isRefreshing)
                .accessibilityHint("Refreshes Codex usage")

                if !snapshot.usageBars.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Usage")
                            .font(.headline)

                        TokenUsageChartView(
                            bars: Array(snapshot.usageBars.suffix(usageBarCount)),
                            summary: snapshot.usageSummary
                        )
                    }
                }

                if snapshot.trend.count >= 2 {
                    VStack(alignment: .leading, spacing: 5) {
                        Text("7 days")
                            .font(.headline)

                        TrendChartView(points: snapshot.trend)
                    }
                }

                if !snapshot.usageBars.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("30 days")
                            .font(.headline)

                        MonthlyUsageSummaryView(bars: Array(snapshot.usageBars.suffix(30)))
                    }
                }
            }
        }
    }

    private var visibleQuotaLimits: [UsageLimitBucket] {
        snapshot.limits.filter { $0.kind != .contextWindow }
    }

    private func horizontalPadding(for width: CGFloat) -> CGFloat {
        #if os(iOS)
        return AdaptivePhoneLayout.horizontalPadding(for: width)
        #else
        return 2
        #endif
    }

    private func contentWidth(for width: CGFloat) -> CGFloat {
        #if os(iOS)
        return AdaptivePhoneLayout.contentWidth(for: width)
        #else
        return max(width - horizontalPadding(for: width) * 2, 0)
        #endif
    }

    private func visibleUsageBarCount(for width: CGFloat) -> Int {
        #if os(iOS)
        return AdaptivePhoneLayout.visibleUsageBarCount(for: width)
        #else
        return 7
        #endif
    }
}
