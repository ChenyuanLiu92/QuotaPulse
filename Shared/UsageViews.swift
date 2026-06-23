//
//  UsageViews.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/19.
//

import SwiftUI

enum AdaptivePhoneLayout {
    static func horizontalPadding(for width: CGFloat) -> CGFloat {
        if width < 360 {
            return 12
        }
        if width < 430 {
            return 16
        }
        return 20
    }

    static func contentWidth(for width: CGFloat) -> CGFloat {
        let padding = horizontalPadding(for: width)
        let availableWidth = max(width - padding * 2, 0)
        let maxWidth: CGFloat = width >= 700 ? 680 : 560
        return min(availableWidth, maxWidth)
    }

    static func visibleUsageBarCount(for width: CGFloat) -> Int {
        if width < 360 {
            return 7
        }
        if width < 390 {
            return 8
        }
        if width < 430 {
            return 10
        }
        if width < 700 {
            return 12
        }
        return 14
    }
}

struct ProviderCardView: View {
    let snapshot: UsageSnapshot

    var body: some View {
        HStack(spacing: 10) {
            ProviderIcon(kind: snapshot.provider, health: snapshot.health)

            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 5) {
                    Text(snapshot.provider.displayName)
                        .font(.headline)
                        .lineLimit(1)

                    if !snapshot.isAvailable {
                        Text("Soon")
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: Capsule())
                    }
                }

                Text(snapshot.provider.shortDescription)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                if snapshot.isAvailable {
                    Text("\(snapshot.remainingPercentLabel) remaining")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(healthColor(snapshot.health))
                        .lineLimit(1)
                } else {
                    Text("Proxy slot reserved")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }

            Spacer(minLength: 4)

            if snapshot.isAvailable {
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 64, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var accessibilityLabel: String {
        if snapshot.isAvailable {
            return "\(snapshot.provider.displayName), \(snapshot.remainingPercentLabel) remaining, \(snapshot.health.label)"
        }

        return "\(snapshot.provider.displayName), coming soon"
    }
}

struct CodexSummaryHeaderView: View {
    let snapshot: UsageSnapshot

    var body: some View {
        HStack(spacing: 10) {
            ProviderIcon(kind: snapshot.provider, health: snapshot.health)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 5) {
                    Text("OpenAI Codex")
                        .font(.headline)
                        .lineLimit(1)

                    if let planName = snapshot.accountSummary?.planName {
                        Text(planName)
                            .font(.caption2.weight(.semibold))
                            .padding(.horizontal, 5)
                            .padding(.vertical, 2)
                            .background(.green.opacity(0.18), in: Capsule())
                    }
                }

                Text(snapshot.accountSummary?.modelName ?? snapshot.limitLabel)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(snapshot.accountSummary?.accountLabel ?? "\(snapshot.remainingPercentLabel) left")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer(minLength: 4)

            Image(systemName: "chevron.right")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(10)
        .frame(maxWidth: .infinity, minHeight: 70, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(accessibilityLabel)
    }

    private var accessibilityLabel: String {
        let plan = snapshot.accountSummary?.planName ?? snapshot.limitLabel
        let model = snapshot.accountSummary?.modelName ?? "unknown model"
        return "OpenAI Codex, \(plan), \(model), \(snapshot.health.label)"
    }
}

struct CompactCodexHeaderView: View {
    let snapshot: UsageSnapshot

    var body: some View {
        HStack(spacing: 8) {
            ProviderIcon(kind: snapshot.provider, health: snapshot.health)
                .frame(width: 30, height: 30)

            VStack(alignment: .leading, spacing: 2) {
                Text("OpenAI Codex")
                    .font(.headline)
                    .lineLimit(1)

                Text(compactSubtitle)
                    .font(.caption2.weight(.medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }

            Spacer(minLength: 4)

            Text(snapshot.health.label)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(healthColor(snapshot.health))
                .lineLimit(1)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("OpenAI Codex, \(compactSubtitle), \(snapshot.health.label)")
    }

    private var compactSubtitle: String {
        let plan = snapshot.accountSummary?.planName ?? snapshot.limitLabel
        let model = snapshot.accountSummary?.modelName ?? snapshot.provider.displayName
        return "\(plan) / \(model)"
    }
}

struct WarningBannerView: View {
    let message: String

    var body: some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.caption)
                .foregroundStyle(.orange)
                .frame(width: 16)

            Text(message)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.12), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel(message)
    }
}

struct EmptyCodexStateView: View {
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "wifi.slash")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.secondary)

            Text("Not connected")
                .font(.headline)
                .lineLimit(1)

            Text("Tap refresh")
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, minHeight: 96)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Not connected. Tap refresh.")
    }
}

struct UsageLimitSectionView: View {
    let title: String?
    let buckets: [UsageLimitBucket]

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            if let title {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)
                    .padding(.horizontal, 2)
            }

            ForEach(buckets) { bucket in
                UsageBarView(bucket: bucket)
            }
        }
    }
}

struct UsageBarView: View {
    let bucket: UsageLimitBucket
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            header

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(0.11))

                    Capsule()
                        .fill(healthColor(bucket.health))
                        .frame(width: max(6, proxy.size.width * progress))
                }
            }
            .frame(height: 8)

            Text(bucket.detail)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 2)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .frame(maxWidth: .infinity, minHeight: 58, alignment: .leading)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(bucket.accessibilityLabel)
        .accessibilityIdentifier("limit-\(bucket.kind.rawValue)")
    }

    private var progress: CGFloat {
        CGFloat(min(max(bucket.remainingPercent ?? 0, 0), 1))
    }

    @ViewBuilder
    private var header: some View {
        if dynamicTypeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 2) {
                titleText
                remainingText
            }
        } else {
            HStack(alignment: .firstTextBaseline) {
                titleText

                Spacer(minLength: 6)

                remainingText
            }
        }
    }

    private var titleText: some View {
        Text(bucket.title)
            .font(.caption.weight(.semibold))
            .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var remainingText: some View {
        Text("\(bucket.remainingPercentLabel) left")
            .font(.caption.weight(.bold))
            .monospacedDigit()
            .foregroundStyle(healthColor(bucket.health))
            .lineLimit(1)
    }
}

struct RefreshStatusView: View {
    let state: RefreshState
    let lastUpdatedAt: Date?

    var body: some View {
        HStack(spacing: 6) {
            statusIcon

            Text(statusText)
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(statusLineLimit)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, minHeight: 22, alignment: .center)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(statusText)
    }

    @ViewBuilder
    private var statusIcon: some View {
        switch state {
        case .refreshing:
            ProgressView()
                .controlSize(.mini)
        case .success:
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
        case .failed:
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(.orange)
        case .idle:
            Image(systemName: "clock")
                .foregroundStyle(.secondary)
        }
    }

    private var statusText: String {
        switch state {
        case .refreshing:
            return String(localized: "Refreshing...")
        case .success:
            return String(localized: "Updated just now")
        case .failed(let message):
            return message
        case .idle:
            guard let lastUpdatedAt else {
                return String(localized: "Not updated")
            }
            return String(
                format: String(localized: "Updated %@"),
                relativeFormatter.localizedString(for: lastUpdatedAt, relativeTo: Date())
            )
        }
    }

    private var statusLineLimit: Int {
        if case .failed = state {
            return 2
        }

        return 1
    }
}

struct MetricPillView: View {
    let title: String
    let value: String
    let symbolName: String

    var body: some View {
        HStack(spacing: 6) {
            Image(systemName: symbolName)
                .font(.caption)
                .foregroundStyle(.cyan)
                .frame(width: 16)

            VStack(alignment: .leading, spacing: 1) {
                Text(title)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)

                Text(value)
                    .font(.caption.weight(.semibold))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .frame(maxWidth: .infinity, minHeight: 44)
        .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}

struct InfoRowView: View {
    let title: String
    let value: String
    let symbolName: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbolName)
                .font(.caption)
                .foregroundStyle(.cyan)
                .frame(width: 16)

            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)

            Spacer(minLength: 4)

            Text(value)
                .font(.caption.weight(.semibold))
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, minHeight: 32)
        .accessibilityElement(children: .combine)
    }
}

struct TrendChartView: View {
    let points: [UsageTrendPoint]

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width
            let height = proxy.size.height
            let step = points.count > 1 ? width / CGFloat(points.count - 1) : width
            let mapped = points.enumerated().map { index, point in
                CGPoint(
                    x: CGFloat(index) * step,
                    y: height - CGFloat(min(max(point.remainingPercent, 0), 1)) * height
                )
            }

            ZStack {
                Path { path in
                    guard let first = mapped.first else { return }
                    path.move(to: first)
                    for point in mapped.dropFirst() {
                        path.addLine(to: point)
                    }
                }
                .stroke(.cyan, style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round))

                ForEach(Array(mapped.enumerated()), id: \.offset) { _, point in
                    Circle()
                        .fill(.cyan)
                        .frame(width: 5, height: 5)
                        .position(point)
                }
            }
        }
        .frame(height: 52)
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(trendAccessibilityLabel)
    }

    private var trendAccessibilityLabel: String {
        guard let first = points.first, let last = points.last else {
            return String(localized: "Seven day remaining quota trend")
        }

        let start = percentLabel(first.remainingPercent)
        let latest = percentLabel(last.remainingPercent)
        let lowest = percentLabel(points.map(\.remainingPercent).min() ?? last.remainingPercent)
        let highest = percentLabel(points.map(\.remainingPercent).max() ?? last.remainingPercent)
        let direction = trendDirectionLabel(from: first.remainingPercent, to: last.remainingPercent)

        return String(
            format: String(localized: "Seven day remaining quota trend, %@ from %@ to %@. Lowest %@, highest %@."),
            direction,
            start,
            latest,
            lowest,
            highest
        )
    }

    private func percentLabel(_ value: Double) -> String {
        "\(Int((value * 100).rounded()))%"
    }

    private func trendDirectionLabel(from start: Double, to end: Double) -> String {
        let delta = end - start
        if abs(delta) < 0.005 {
            return String(localized: "unchanged")
        }
        if delta > 0 {
            return String(localized: "increased")
        }
        return String(localized: "decreased")
    }
}

struct MonthlyUsageSummaryView: View {
    let bars: [TokenUsageBar]

    private var totalTokens: Int {
        bars.reduce(0) { $0 + $1.totalTokens }
    }

    private var dailyAverageTokens: Int {
        guard !bars.isEmpty else {
            return 0
        }
        return Int((Double(totalTokens) / Double(bars.count)).rounded())
    }

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                metricPills
            }

            VStack(spacing: 8) {
                metricPills
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel(String(localized: "Thirty day token usage summary"))
    }

    @ViewBuilder
    private var metricPills: some View {
        MetricPillView(
            title: String(localized: "Total"),
            value: compactTokenLabel(totalTokens),
            symbolName: "calendar"
        )

        MetricPillView(
            title: String(localized: "Active avg"),
            value: compactTokenLabel(dailyAverageTokens),
            symbolName: "divide.circle"
        )
    }
}

struct TokenUsageChartView: View {
    let bars: [TokenUsageBar]
    let summary: TokenUsageSummary?

    private var maxTokens: Int {
        max(bars.map(\.totalTokens).max() ?? 1, 1)
    }

    private var visibleSegmentKinds: [TokenUsageSegmentKind] {
        var kinds: [TokenUsageSegmentKind] = []
        for segment in bars.flatMap(\.segments) where !kinds.contains(segment.kind) {
            kinds.append(segment.kind)
        }
        return kinds
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    summaryMetrics
                }

                VStack(spacing: 8) {
                    summaryMetrics
                }
            }

            HStack(alignment: .bottom, spacing: chartSpacing) {
                ForEach(bars) { bar in
                    TokenUsageBarView(bar: bar, maxTokens: maxTokens)
                }
            }
            .frame(maxWidth: .infinity, minHeight: 74, alignment: .bottom)
            .padding(.horizontal, 8)
            .padding(.top, 8)
            .padding(.bottom, 6)
            .background(.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 8, style: .continuous))

            if shouldShowLegend {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        legendItems
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        legendItems
                    }
                }
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityLabel(String(localized: "Usage tokens bar chart"))
    }

    private var shouldShowLegend: Bool {
        visibleSegmentKinds.count > 1 || visibleSegmentKinds.contains { $0 != .total }
    }

    private var chartSpacing: CGFloat {
        bars.count > 12 ? 3 : 4
    }

    @ViewBuilder
    private var summaryMetrics: some View {
        if let lifetimeTokens = summary?.lifetimeTokens {
            MetricPillView(title: String(localized: "Lifetime"), value: compactTokenLabel(lifetimeTokens), symbolName: "sum")
        }
        if let peakDailyTokens = summary?.peakDailyTokens {
            MetricPillView(title: String(localized: "Peak daily"), value: compactTokenLabel(peakDailyTokens), symbolName: "chart.bar.fill")
        }
    }

    @ViewBuilder
    private var legendItems: some View {
        ForEach(visibleSegmentKinds, id: \.rawValue) { kind in
            TokenUsageLegendItem(kind: kind)
        }
    }
}

private struct TokenUsageBarView: View {
    let bar: TokenUsageBar
    let maxTokens: Int

    var body: some View {
        VStack(spacing: 3) {
            GeometryReader { proxy in
                VStack(spacing: 0) {
                    Spacer(minLength: 0)
                    VStack(spacing: 0) {
                        ForEach(displaySegments.reversed()) { segment in
                            Rectangle()
                                .fill(color(for: segment.kind))
                                .frame(height: max(2, proxy.size.height * segmentHeight(segment)))
                        }
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
                }
            }
            .frame(height: 54)

            Text(dayLabel(bar.date))
                .font(.system(size: 7, weight: .medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private var displaySegments: [TokenUsageSegment] {
        if bar.segments.isEmpty {
            return [TokenUsageSegment(kind: .total, label: String(localized: "Total"), tokens: bar.totalTokens)]
        }
        return bar.segments
    }

    private func segmentHeight(_ segment: TokenUsageSegment) -> CGFloat {
        CGFloat(segment.tokens) / CGFloat(maxTokens)
    }

    private var accessibilityLabel: String {
        let total = String(
            format: String(localized: "%@, %@ tokens"),
            dayLabel(bar.date),
            compactTokenLabel(bar.totalTokens)
        )

        guard !bar.segments.isEmpty else {
            return total
        }

        let segments = bar.segments.map { segment in
            String(
                format: String(localized: "%@ %@ tokens"),
                label(for: segment.kind),
                compactTokenLabel(segment.tokens)
            )
        }

        return ([total] + segments).joined(separator: ", ")
    }
}

private struct TokenUsageLegendItem: View {
    let kind: TokenUsageSegmentKind

    var body: some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color(for: kind))
                .frame(width: 6, height: 6)
            Text(label(for: kind))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }
}

private func color(for kind: TokenUsageSegmentKind) -> Color {
    switch kind {
    case .total:
        .cyan
    case .cli:
        .green
    case .uncategorized:
        .orange
    case .other:
        .gray
    }
}

private func label(for kind: TokenUsageSegmentKind) -> String {
    switch kind {
    case .total:
        String(localized: "Total")
    case .cli:
        String(localized: "CLI")
    case .uncategorized:
        String(localized: "Uncategorized")
    case .other:
        String(localized: "Other")
    }
}

private func dayLabel(_ date: Date) -> String {
    tokenUsageDayFormatter.string(from: date)
}

func compactTokenLabel(_ tokens: Int) -> String {
    if tokens >= 1_000_000_000 {
        return String(format: "%.1fB", Double(tokens) / 1_000_000_000)
    }
    if tokens >= 1_000_000 {
        return String(format: "%.1fM", Double(tokens) / 1_000_000)
    }
    if tokens >= 1_000 {
        return String(format: "%.1fK", Double(tokens) / 1_000)
    }
    return "\(tokens)"
}

struct ProviderIcon: View {
    let kind: UsageProviderKind
    let health: UsageHealth

    var body: some View {
        Image(systemName: kind.symbolName)
            .font(.headline)
            .foregroundStyle(.black)
            .frame(width: 34, height: 34)
            .background(healthColor(health), in: Circle())
            .accessibilityHidden(true)
    }
}

func healthColor(_ health: UsageHealth) -> Color {
    switch health {
    case .healthy:
        .green
    case .warning:
        .orange
    case .critical:
        .red
    case .unavailable:
        .gray
    }
}

private let relativeFormatter: RelativeDateTimeFormatter = {
    let formatter = RelativeDateTimeFormatter()
    formatter.unitsStyle = .short
    return formatter
}()

private let tokenUsageDayFormatter: DateFormatter = {
    let formatter = DateFormatter()
    formatter.setLocalizedDateFormatFromTemplate("Md")
    return formatter
}()
