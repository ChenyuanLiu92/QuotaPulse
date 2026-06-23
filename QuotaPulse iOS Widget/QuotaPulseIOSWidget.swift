//
//  QuotaPulseIOSWidget.swift
//  QuotaPulse iOS Widget
//
//  Created by Codex on 2026/6/22.
//

import SwiftUI
import WidgetKit

private let appGroupIdentifier = "group.com.example.quotapulse"
private let codexSnapshotKey = "cachedCodexSnapshot"
private let codexMetadataKey = "cachedCodexSnapshotMetadata"

struct QuotaPulseIOSEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetUsageSnapshot?
    let metadata: WidgetCacheMetadata?

    var lowestRemainingPercent: Double? {
        snapshot?.limits.compactMap(\.remainingPercent).min() ?? snapshot?.remainingPercent
    }
}

struct QuotaPulseIOSTimelineProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuotaPulseIOSEntry {
        QuotaPulseIOSEntry(date: Date(), snapshot: WidgetUsageSnapshot.placeholder, metadata: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (QuotaPulseIOSEntry) -> Void) {
        completion(QuotaPulseIOSEntry(date: Date(), snapshot: loadSnapshot() ?? .placeholder, metadata: loadMetadata()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuotaPulseIOSEntry>) -> Void) {
        let entry = QuotaPulseIOSEntry(date: Date(), snapshot: loadSnapshot(), metadata: loadMetadata())
        completion(Timeline(entries: [entry], policy: .after(Date(timeIntervalSinceNow: 30 * 60))))
    }

    private func loadSnapshot() -> WidgetUsageSnapshot? {
        guard let defaults = UserDefaults(suiteName: appGroupIdentifier) else {
            return nil
        }
        guard let data = defaults.data(forKey: codexSnapshotKey) else {
            return nil
        }
        return try? JSONDecoder().decode(WidgetUsageSnapshot.self, from: data)
    }

    private func loadMetadata() -> WidgetCacheMetadata? {
        guard let defaults = UserDefaults(suiteName: appGroupIdentifier) else {
            return nil
        }
        guard let data = defaults.data(forKey: codexMetadataKey) else {
            return nil
        }
        return try? JSONDecoder().decode(WidgetCacheMetadata.self, from: data)
    }
}

struct QuotaPulseIOSWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: QuotaPulseIOSEntry

    var body: some View {
        switch family {
        case .systemMedium:
            mediumView
        default:
            smallView
        }
    }

    private var smallView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "sparkles")
                Text("Codex")
                    .font(.headline)
            }
            Spacer(minLength: 0)
            Text(percentText)
                .font(.system(size: 34, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(healthColor)
            Text(subtitleText)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var mediumView: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Codex", systemImage: "sparkles")
                    .font(.headline)
                Spacer()
                Text(percentText)
                    .font(.title2.weight(.bold))
                    .monospacedDigit()
                    .foregroundStyle(healthColor)
            }

            if let limits = entry.snapshot?.limits, !limits.isEmpty {
                VStack(spacing: 7) {
                    ForEach(Array(limits.prefix(3))) { limit in
                        WidgetLimitRow(limit: limit)
                    }
                }
            } else {
                Text("Codex not connected")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
            }

            Text(subtitleText)
                .font(.caption2)
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var percentText: String {
        guard let remaining = entry.lowestRemainingPercent else {
            return "--%"
        }
        return "\(Int((remaining * 100).rounded()))%"
    }

    private var subtitleText: String {
        if entry.snapshot == nil {
            return String(localized: "No saved data")
        }
        if isStale {
            return String(localized: "Stale data")
        }
        guard let lastUpdatedAt = entry.snapshot?.lastUpdatedAt else {
            return String(localized: "No saved data")
        }
        return String(format: String(localized: "Updated %@"), relativeFormatter.localizedString(for: lastUpdatedAt, relativeTo: Date()))
    }

    private var isStale: Bool {
        guard let lastSuccessfulRefreshAt = entry.metadata?.lastSuccessfulRefreshAt else {
            return entry.snapshot != nil
        }
        return Date().timeIntervalSince(lastSuccessfulRefreshAt) > 30 * 60
    }

    private var healthColor: Color {
        guard let remaining = entry.lowestRemainingPercent else {
            return .gray
        }
        if remaining <= 0.15 { return .red }
        if remaining <= 0.35 { return .orange }
        return .green
    }
}

private struct WidgetLimitRow: View {
    let limit: WidgetUsageLimitBucket

    var body: some View {
        HStack(spacing: 8) {
            Text(limit.title)
                .font(.caption.weight(.semibold))
                .lineLimit(1)
            GeometryReader { proxy in
                Capsule()
                    .fill(.secondary.opacity(0.18))
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(color)
                            .frame(width: max(5, proxy.size.width * progress))
                    }
            }
            .frame(height: 7)
            Text(percentText)
                .font(.caption.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(color)
                .frame(width: 38, alignment: .trailing)
        }
    }

    private var progress: CGFloat {
        CGFloat(min(max(limit.remainingPercent ?? 0, 0), 1))
    }

    private var percentText: String {
        guard let remaining = limit.remainingPercent else {
            return "--%"
        }
        return "\(Int((remaining * 100).rounded()))%"
    }

    private var color: Color {
        guard let remaining = limit.remainingPercent else {
            return .gray
        }
        if remaining <= 0.15 { return .red }
        if remaining <= 0.35 { return .orange }
        return .green
    }
}

@main
struct QuotaPulseIOSWidget: Widget {
    let kind = "QuotaPulseIOSWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuotaPulseIOSTimelineProvider()) { entry in
            QuotaPulseIOSWidgetView(entry: entry)
        }
        .configurationDisplayName("QuotaPulse")
        .description("Shows the lowest saved Codex quota.")
        .supportedFamilies([.systemSmall, .systemMedium])
    }
}

struct WidgetUsageSnapshot: Decodable {
    let remainingPercent: Double?
    let lastUpdatedAt: Date?
    let limits: [WidgetUsageLimitBucket]

    static let placeholder = WidgetUsageSnapshot(
        remainingPercent: 0.82,
        lastUpdatedAt: Date(),
        limits: [
            WidgetUsageLimitBucket(title: "5h", remainingPercent: 0.82),
            WidgetUsageLimitBucket(title: "Weekly", remainingPercent: 0.68)
        ]
    )
}

struct WidgetUsageLimitBucket: Decodable, Identifiable {
    let title: String
    let remainingPercent: Double?

    var id: String { title }
}

struct WidgetCacheMetadata: Decodable {
    let lastSuccessfulRefreshAt: Date?
    let lastFailureAt: Date?
    let lastFailureMessage: String?
}

private let relativeFormatter: RelativeDateTimeFormatter = {
    let formatter = RelativeDateTimeFormatter()
    formatter.unitsStyle = .short
    return formatter
}()
