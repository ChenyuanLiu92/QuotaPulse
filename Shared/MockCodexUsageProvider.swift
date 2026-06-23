//
//  MockCodexUsageProvider.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/19.
//

import Foundation

struct MockCodexUsageProvider: UsageProvider {
    let kind: UsageProviderKind = .codex
    private let shouldFail: Bool
    private let baseRemainingPercent: Double
    private let responseDelayNanoseconds: UInt64
    private let now: () -> Date

    init(
        shouldFail: Bool = false,
        baseRemainingPercent: Double = 0.68,
        responseDelayNanoseconds: UInt64 = 650_000_000,
        now: @escaping () -> Date = Date.init
    ) {
        self.shouldFail = shouldFail
        self.baseRemainingPercent = baseRemainingPercent
        self.responseDelayNanoseconds = responseDelayNanoseconds
        self.now = now
    }

    func fetchUsage() async throws -> UsageSnapshot {
        if responseDelayNanoseconds > 0 {
            try await Task.sleep(nanoseconds: responseDelayNanoseconds)
        }

        if shouldFail {
            throw UsageProviderError.offline
        }

        let currentDate = now()
        let jitter = Double(Int(currentDate.timeIntervalSince1970) % 7) / 100
        let remaining = min(max(baseRemainingPercent - jitter, 0.08), 0.96)

        return UsageSnapshot(
            provider: .codex,
            remainingPercent: remaining,
            usedToday: 32.4 + jitter * 100,
            limitLabel: "Plus plan",
            resetAt: Calendar.current.date(byAdding: .hour, value: 9, to: currentDate),
            lastUpdatedAt: currentDate,
            accountSummary: UsageAccountSummary(
                accountLabel: "demo@example.com",
                planName: "Plus",
                modelName: "gpt-5.5",
                warningMessage: "limits may be stale - refresh again shortly.",
                isStale: true
            ),
            limits: Self.makeLimits(primaryRemaining: remaining),
            trend: makeTrend(now: currentDate, currentRemaining: remaining),
            usageSummary: TokenUsageSummary(
                lifetimeTokens: 12_345_678,
                peakDailyTokens: 1_234_567,
                currentStreakDays: 2,
                longestStreakDays: 13
            ),
            usageBars: makeUsageBars(now: currentDate),
            isAvailable: true
        )
    }

    static func makeLimits(primaryRemaining: Double = 0.96) -> [UsageLimitBucket] {
        [
            UsageLimitBucket(
                kind: .contextWindow,
                group: .context,
                title: "Context",
                remainingPercent: 0.80,
                detail: "61.7K used / 258K"
            ),
            UsageLimitBucket(
                kind: .codexFiveHour,
                group: .codex,
                title: "5h limit",
                remainingPercent: primaryRemaining,
                detail: "resets 16:24"
            ),
            UsageLimitBucket(
                kind: .codexWeekly,
                group: .codex,
                title: "Weekly limit",
                remainingPercent: 0.93,
                detail: "resets 12:26 on 25 Jun"
            ),
            UsageLimitBucket(
                kind: .sparkFiveHour,
                group: .modelSpecific,
                title: "Spark 5h",
                remainingPercent: 1.00,
                detail: "resets 17:14"
            ),
            UsageLimitBucket(
                kind: .sparkWeekly,
                group: .modelSpecific,
                title: "Spark Weekly",
                remainingPercent: 1.00,
                detail: "resets 12:14 on 26 Jun"
            )
        ]
    }

    private func makeTrend(now: Date, currentRemaining: Double) -> [UsageTrendPoint] {
        let calendar = Calendar.current
        let offsets: [Double] = [0.82, 0.76, 0.71, 0.74, 0.69, 0.66, currentRemaining]

        return offsets.enumerated().compactMap { index, value in
            guard let date = calendar.date(byAdding: .day, value: index - 6, to: now) else {
                return nil
            }

            return UsageTrendPoint(date: date, remainingPercent: value)
        }
    }

    private func makeUsageBars(now: Date) -> [TokenUsageBar] {
        let calendar = Calendar.current
        return (0..<14).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset - 13, to: now) else {
                return nil
            }

            let cliTokens = 1_000_000 + offset * 380_000
            let uncategorizedTokens = offset.isMultiple(of: 3) ? 450_000 : 0
            let segments = [
                TokenUsageSegment(kind: .cli, label: "CLI", tokens: cliTokens),
                TokenUsageSegment(kind: .uncategorized, label: "Uncategorized", tokens: uncategorizedTokens),
            ].filter { $0.tokens > 0 }

            return TokenUsageBar(
                date: date,
                totalTokens: segments.map(\.tokens).reduce(0, +),
                segments: segments
            )
        }
    }
}
