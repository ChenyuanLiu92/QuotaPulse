//
//  UsageModels.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/19.
//

import Foundation

enum UsageProviderKind: String, CaseIterable, Identifiable, Codable {
    case codex
    case claudeCode

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .codex:
            "Codex"
        case .claudeCode:
            "Claude Code"
        }
    }

    var shortDescription: String {
        switch self {
        case .codex:
            String(localized: "OpenAI coding agent")
        case .claudeCode:
            String(localized: "Coming soon")
        }
    }

    var symbolName: String {
        switch self {
        case .codex:
            "sparkles"
        case .claudeCode:
            "hammer"
        }
    }
}

enum UsageHealth: String {
    case healthy
    case warning
    case critical
    case unavailable

    init(remainingPercent: Double?) {
        guard let remainingPercent else {
            self = .unavailable
            return
        }

        if remainingPercent <= 0.15 {
            self = .critical
        } else if remainingPercent <= 0.35 {
            self = .warning
        } else {
            self = .healthy
        }
    }

    var label: String {
        switch self {
        case .healthy:
            String(localized: "Healthy")
        case .warning:
            String(localized: "Low")
        case .critical:
            String(localized: "Critical")
        case .unavailable:
            String(localized: "Unavailable")
        }
    }
}

enum UsageLimitGroup: String, CaseIterable, Identifiable, Codable {
    case context
    case codex
    case modelSpecific

    var id: String { rawValue }

    var title: String {
        switch self {
        case .context:
            String(localized: "Session")
        case .codex:
            "Codex"
        case .modelSpecific:
            String(localized: "Model")
        }
    }
}

enum UsageLimitKind: String, Identifiable, Codable {
    case contextWindow
    case codexFiveHour
    case codexWeekly
    case sparkFiveHour
    case sparkWeekly

    var id: String { rawValue }
}

struct UsageAccountSummary: Codable, Equatable, Hashable {
    let accountLabel: String
    let planName: String
    let modelName: String
    let warningMessage: String?
    let isStale: Bool
}

struct UsageLimitBucket: Codable, Identifiable, Equatable, Hashable {
    let kind: UsageLimitKind
    let group: UsageLimitGroup
    let title: String
    let remainingPercent: Double?
    let detail: String

    var id: UsageLimitKind { kind }
    var health: UsageHealth { UsageHealth(remainingPercent: remainingPercent) }

    var remainingPercentLabel: String {
        guard let remainingPercent else {
            return "--"
        }

        return "\(Int((remainingPercent * 100).rounded()))%"
    }

    var accessibilityLabel: String {
        if let remainingPercent {
            let percent = Int((remainingPercent * 100).rounded())
            return String(localized: "\(title), \(percent) percent left, \(detail)")
        }

        return String(localized: "\(title), unavailable, \(detail)")
    }
}

struct UsageTrendPoint: Codable, Identifiable, Equatable, Hashable {
    let date: Date
    let remainingPercent: Double

    var id: TimeInterval { date.timeIntervalSince1970 }
}

struct TokenUsageSummary: Codable, Equatable, Hashable {
    let lifetimeTokens: Int?
    let peakDailyTokens: Int?
    let currentStreakDays: Int?
    let longestStreakDays: Int?
}

enum TokenUsageSegmentKind: String, Codable, Equatable, Hashable {
    case total
    case cli
    case uncategorized
    case other
}

struct TokenUsageSegment: Codable, Identifiable, Equatable, Hashable {
    let kind: TokenUsageSegmentKind
    let label: String
    let tokens: Int

    var id: String { "\(kind.rawValue)-\(label)" }
}

struct TokenUsageBar: Codable, Identifiable, Equatable, Hashable {
    let date: Date
    let totalTokens: Int
    let segments: [TokenUsageSegment]

    var id: TimeInterval { date.timeIntervalSince1970 }
}

struct UsageSnapshot: Codable, Identifiable, Equatable, Hashable {
    let provider: UsageProviderKind
    let remainingPercent: Double?
    let usedToday: Double?
    let limitLabel: String
    let resetAt: Date?
    let lastUpdatedAt: Date?
    let accountSummary: UsageAccountSummary?
    let limits: [UsageLimitBucket]
    let trend: [UsageTrendPoint]
    let usageSummary: TokenUsageSummary?
    let usageBars: [TokenUsageBar]
    let isAvailable: Bool

    var id: UsageProviderKind { provider }

    init(
        provider: UsageProviderKind,
        remainingPercent: Double?,
        usedToday: Double?,
        limitLabel: String,
        resetAt: Date?,
        lastUpdatedAt: Date?,
        accountSummary: UsageAccountSummary?,
        limits: [UsageLimitBucket],
        trend: [UsageTrendPoint],
        usageSummary: TokenUsageSummary?,
        usageBars: [TokenUsageBar],
        isAvailable: Bool
    ) {
        self.provider = provider
        self.remainingPercent = remainingPercent
        self.usedToday = usedToday
        self.limitLabel = limitLabel
        self.resetAt = resetAt
        self.lastUpdatedAt = lastUpdatedAt
        self.accountSummary = accountSummary
        self.limits = limits
        self.trend = trend
        self.usageSummary = usageSummary
        self.usageBars = usageBars
        self.isAvailable = isAvailable
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        provider = try container.decode(UsageProviderKind.self, forKey: .provider)
        remainingPercent = try container.decodeIfPresent(Double.self, forKey: .remainingPercent)
        usedToday = try container.decodeIfPresent(Double.self, forKey: .usedToday)
        limitLabel = try container.decode(String.self, forKey: .limitLabel)
        resetAt = try container.decodeIfPresent(Date.self, forKey: .resetAt)
        lastUpdatedAt = try container.decodeIfPresent(Date.self, forKey: .lastUpdatedAt)
        accountSummary = try container.decodeIfPresent(UsageAccountSummary.self, forKey: .accountSummary)
        limits = try container.decode([UsageLimitBucket].self, forKey: .limits)
        trend = try container.decode([UsageTrendPoint].self, forKey: .trend)
        usageSummary = try container.decodeIfPresent(TokenUsageSummary.self, forKey: .usageSummary)
        usageBars = try container.decodeIfPresent([TokenUsageBar].self, forKey: .usageBars) ?? []
        isAvailable = try container.decode(Bool.self, forKey: .isAvailable)
    }

    var health: UsageHealth {
        guard isAvailable else {
            return .unavailable
        }

        let limitRemaining = limits.compactMap(\.remainingPercent).min()
        return UsageHealth(remainingPercent: limitRemaining ?? remainingPercent)
    }

    var remainingPercentLabel: String {
        guard let remainingPercent = primaryLimit?.remainingPercent ?? remainingPercent else {
            return "--"
        }

        return "\(Int((remainingPercent * 100).rounded()))%"
    }

    var primaryLimit: UsageLimitBucket? {
        limits.first { $0.kind == .codexFiveHour } ?? limits.first
    }

    var lowestRemainingPercent: Double? {
        limits.compactMap(\.remainingPercent).min() ?? remainingPercent
    }

    static func comingSoon(provider: UsageProviderKind) -> UsageSnapshot {
        UsageSnapshot(
            provider: provider,
            remainingPercent: nil,
            usedToday: nil,
            limitLabel: String(localized: "Not connected"),
            resetAt: nil,
            lastUpdatedAt: nil,
            accountSummary: nil,
            limits: [],
            trend: [],
            usageSummary: nil,
            usageBars: [],
            isAvailable: false
        )
    }
}

enum RefreshState: Equatable {
    case idle
    case refreshing
    case success(Date)
    case failed(String)

    var isRefreshing: Bool {
        if case .refreshing = self {
            return true
        }
        return false
    }
}

protocol UsageProvider {
    var kind: UsageProviderKind { get }
    func fetchUsage() async throws -> UsageSnapshot
}

enum UsageProviderError: Error, Equatable {
    case offline
    case invalidResponse
    case unauthorized
    case invalidConfiguration(String)
    case backendUnavailable(String?)
    case transport(String)
}

extension UsageProviderError {
    var userMessage: String {
        switch self {
        case .offline:
            String(localized: "Cannot reach backend. Check Mac IP and server.")
        case .invalidResponse:
            String(localized: "Backend response is invalid.")
        case .unauthorized:
            String(localized: "Token rejected. Check backend token.")
        case .invalidConfiguration(let message):
            message
        case .backendUnavailable(let message):
            message?.isEmpty == false ? message! : String(localized: "Codex backend unavailable.")
        case .transport(let message):
            message
        }
    }
}
