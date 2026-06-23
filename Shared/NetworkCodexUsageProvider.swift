//
//  NetworkCodexUsageProvider.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/19.
//

import Foundation

struct NetworkCodexUsageProvider: UsageProvider {
    let kind: UsageProviderKind = .codex

    private let configuredBaseURL: URL?
    private let configuredBearerToken: String?
    private let session: URLSession
    private let decoder: JSONDecoder

    init(
        baseURL: URL? = nil,
        bearerToken: String? = nil,
        session: URLSession = .shared
    ) {
        self.configuredBaseURL = baseURL
        self.configuredBearerToken = bearerToken
        self.session = session
        self.decoder = JSONDecoder()
    }

    func fetchUsage() async throws -> UsageSnapshot {
        guard let baseURL = configuredBaseURL ?? CodexBackendConfig.baseURL else {
            throw UsageProviderError.invalidConfiguration(String(localized: "Enter a valid backend URL."))
        }

        let bearerToken = configuredBearerToken ?? CodexBackendConfig.bearerToken
        guard !bearerToken.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw UsageProviderError.invalidConfiguration(String(localized: "Enter backend token."))
        }

        let endpoint = baseURL.appending(path: "v1/providers/codex/usage")
        var request = URLRequest(url: endpoint)
        request.httpMethod = "GET"
        request.timeoutInterval = 30
        request.setValue("Bearer \(bearerToken)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: request)
        } catch let error as URLError {
            throw UsageProviderError.transport(transportMessage(for: error))
        } catch {
            throw UsageProviderError.offline
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw UsageProviderError.invalidResponse
        }

        guard httpResponse.statusCode == 200 else {
            if httpResponse.statusCode == 401 {
                throw UsageProviderError.unauthorized
            }
            if httpResponse.statusCode == 502 {
                throw UsageProviderError.backendUnavailable(String(localized: "Codex backend is unavailable."))
            }
            throw UsageProviderError.offline
        }

        let payload: CodexUsageResponseDTO
        do {
            payload = try decoder.decode(CodexUsageResponseDTO.self, from: data)
        } catch {
            throw UsageProviderError.invalidResponse
        }
        return try payload.snapshot()
    }

    private func transportMessage(for error: URLError) -> String {
        switch error.code {
        case .cannotFindHost, .cannotConnectToHost, .networkConnectionLost, .notConnectedToInternet, .timedOut:
            String(localized: "Cannot reach backend. Check Mac IP and server.")
        case .appTransportSecurityRequiresSecureConnection:
            String(localized: "HTTP blocked. Check local network URL.")
        default:
            "Network error: \(error.localizedDescription)"
        }
    }
}

private struct CodexUsageResponseDTO: Decodable {
    let provider: UsageProviderKind
    let remainingPercent: Double?
    let usedToday: Double?
    let limitLabel: String
    let resetAt: String?
    let lastUpdatedAt: String?
    let accountSummary: AccountSummaryDTO?
    let limits: [LimitBucketDTO]
    let trend: [TrendPointDTO]
    let usageSummary: UsageSummaryDTO?
    let usageBars: [UsageBarDTO]?
    let isAvailable: Bool

    func snapshot() throws -> UsageSnapshot {
        UsageSnapshot(
            provider: provider,
            remainingPercent: remainingPercent,
            usedToday: usedToday,
            limitLabel: limitLabel,
            resetAt: resetAt.flatMap(parseBackendDate),
            lastUpdatedAt: lastUpdatedAt.flatMap(parseBackendDate),
            accountSummary: accountSummary?.summary,
            limits: limits.map(\.bucket),
            trend: trend.compactMap(\.point),
            usageSummary: usageSummary?.summary,
            usageBars: usageBars?.compactMap(\.bar) ?? [],
            isAvailable: isAvailable
        )
    }
}

private struct UsageSummaryDTO: Decodable {
    let lifetimeTokens: Int?
    let peakDailyTokens: Int?
    let currentStreakDays: Int?
    let longestStreakDays: Int?

    var summary: TokenUsageSummary {
        TokenUsageSummary(
            lifetimeTokens: lifetimeTokens,
            peakDailyTokens: peakDailyTokens,
            currentStreakDays: currentStreakDays,
            longestStreakDays: longestStreakDays
        )
    }
}

private struct AccountSummaryDTO: Decodable {
    let accountLabel: String
    let planName: String
    let modelName: String
    let warningMessage: String?
    let isStale: Bool

    var summary: UsageAccountSummary {
        UsageAccountSummary(
            accountLabel: accountLabel,
            planName: planName,
            modelName: modelName,
            warningMessage: warningMessage,
            isStale: isStale
        )
    }
}

private struct LimitBucketDTO: Decodable {
    let kind: UsageLimitKind
    let group: UsageLimitGroup
    let title: String
    let remainingPercent: Double?
    let detail: String

    var bucket: UsageLimitBucket {
        UsageLimitBucket(
            kind: kind,
            group: group,
            title: title,
            remainingPercent: remainingPercent,
            detail: detail
        )
    }
}

private struct TrendPointDTO: Decodable {
    let date: String
    let remainingPercent: Double

    var point: UsageTrendPoint? {
        guard let parsedDate = parseBackendDate(date) else {
            return nil
        }

        return UsageTrendPoint(date: parsedDate, remainingPercent: remainingPercent)
    }
}

private struct UsageBarDTO: Decodable {
    let date: String
    let totalTokens: Int
    let segments: [UsageSegmentDTO]

    var bar: TokenUsageBar? {
        guard let parsedDate = parseBackendDate(date) else {
            return nil
        }

        return TokenUsageBar(
            date: parsedDate,
            totalTokens: totalTokens,
            segments: segments.map(\.segment)
        )
    }
}

private struct UsageSegmentDTO: Decodable {
    let kind: String
    let label: String
    let tokens: Int

    var segment: TokenUsageSegment {
        TokenUsageSegment(
            kind: TokenUsageSegmentKind(rawValue: kind) ?? .other,
            label: label,
            tokens: tokens
        )
    }
}

nonisolated private func parseBackendDate(_ value: String) -> Date? {
    let isoFormatterWithFractionalSeconds = ISO8601DateFormatter()
    isoFormatterWithFractionalSeconds.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
    if let date = isoFormatterWithFractionalSeconds.date(from: value) {
        return date
    }

    let isoFormatter = ISO8601DateFormatter()
    isoFormatter.formatOptions = [.withInternetDateTime]
    if let date = isoFormatter.date(from: value) {
        return date
    }

    let dayFormatter = DateFormatter()
    dayFormatter.calendar = Calendar(identifier: .gregorian)
    dayFormatter.locale = Locale(identifier: "en_US_POSIX")
    dayFormatter.timeZone = TimeZone(secondsFromGMT: 0)
    dayFormatter.dateFormat = "yyyy-MM-dd"
    return dayFormatter.date(from: value)
}
