//
//  QuotaPulseWidget.swift
//  QuotaPulse Widget
//
//  Created by Codex on 2026/6/22.
//

import SwiftUI
import WidgetKit

private let appGroupIdentifier = "group.com.example.quotapulse"
private let codexSnapshotKey = "cachedCodexSnapshot"
private let codexMetadataKey = "cachedCodexSnapshotMetadata"

struct QuotaPulseWidgetEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetUsageSnapshot?
    let metadata: WidgetCacheMetadata?

    var lowestRemainingPercent: Double? {
        snapshot?.limits.compactMap(\.remainingPercent).min() ?? snapshot?.remainingPercent
    }
}

struct QuotaPulseWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> QuotaPulseWidgetEntry {
        QuotaPulseWidgetEntry(date: Date(), snapshot: WidgetUsageSnapshot.placeholder, metadata: nil)
    }

    func getSnapshot(in context: Context, completion: @escaping (QuotaPulseWidgetEntry) -> Void) {
        completion(QuotaPulseWidgetEntry(date: Date(), snapshot: loadSnapshot() ?? .placeholder, metadata: loadMetadata()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<QuotaPulseWidgetEntry>) -> Void) {
        let entry = QuotaPulseWidgetEntry(date: Date(), snapshot: loadSnapshot(), metadata: loadMetadata())
        let refreshDate = Date(timeIntervalSinceNow: 30 * 60)
        completion(Timeline(entries: [entry], policy: .after(refreshDate)))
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

struct QuotaPulseWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: QuotaPulseWidgetEntry

    var body: some View {
        switch family {
        case .accessoryCircular:
            circularView
        case .accessoryInline:
            Text(inlineText)
        default:
            rectangularView
        }
    }

    private var circularView: some View {
        Gauge(value: entry.lowestRemainingPercent ?? 0) {
            Image(systemName: "sparkles")
        } currentValueLabel: {
            Text(percentText)
                .font(.caption2.weight(.bold))
        }
        .gaugeStyle(.accessoryCircularCapacity)
        .widgetAccentable()
    }

    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 4) {
                Image(systemName: "sparkles")
                Text("Codex")
                    .font(.headline)
            }

            Text(String(format: String(localized: "%@ left"), percentText))
                .font(.caption.weight(.semibold))

            Text(subtitleText)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var inlineText: String {
        guard entry.snapshot != nil else {
            return String(localized: "Codex not connected")
        }
        return String(format: String(localized: "Codex %@ left"), percentText)
    }

    private var percentText: String {
        guard let remaining = entry.lowestRemainingPercent else {
            return "--%"
        }
        return "\(Int((remaining * 100).rounded()))%"
    }

    private var subtitleText: String {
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
}

@main
struct QuotaPulseWidget: Widget {
    let kind = "QuotaPulseWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: QuotaPulseWidgetProvider()) { entry in
            QuotaPulseWidgetView(entry: entry)
        }
        .configurationDisplayName("QuotaPulse")
        .description("Shows the lowest saved Codex quota.")
        .supportedFamilies([.accessoryCircular, .accessoryRectangular, .accessoryInline])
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
            WidgetUsageLimitBucket(remainingPercent: 0.82)
        ]
    )
}

struct WidgetUsageLimitBucket: Decodable {
    let remainingPercent: Double?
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
