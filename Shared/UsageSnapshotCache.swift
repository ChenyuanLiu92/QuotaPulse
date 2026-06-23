//
//  UsageSnapshotCache.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import Foundation

struct UsageSnapshotCache {
    static let appGroupIdentifier = "group.com.example.quotapulse"
    static let codexSnapshotKey = "cachedCodexSnapshot"
    static let codexMetadataKey = "cachedCodexSnapshotMetadata"

    static let shared = UsageSnapshotCache(updateMetadata: UsageSnapshotCache.updateMetadataInDefaults)
    static let disabled = UsageSnapshotCache(
        loadSnapshot: { nil },
        saveSnapshot: { _ in },
        loadMetadata: { UsageSnapshotCacheMetadata() },
        saveMetadata: { _ in },
        updateMetadata: { _ in }
    )

    private let loadSnapshot: () -> UsageSnapshot?
    private let saveSnapshot: (UsageSnapshot) -> Void
    private let loadMetadataValue: () -> UsageSnapshotCacheMetadata
    private let saveMetadataValue: (UsageSnapshotCacheMetadata) -> Void
    private let updateMetadataValue: ((inout UsageSnapshotCacheMetadata) -> Void) -> Void

    init(
        loadSnapshot: @escaping () -> UsageSnapshot? = UsageSnapshotCache.loadFromDefaults,
        saveSnapshot: @escaping (UsageSnapshot) -> Void = UsageSnapshotCache.saveToDefaults,
        loadMetadata: @escaping () -> UsageSnapshotCacheMetadata = UsageSnapshotCache.loadMetadataFromDefaults,
        saveMetadata: @escaping (UsageSnapshotCacheMetadata) -> Void = UsageSnapshotCache.saveMetadataToDefaults,
        updateMetadata: (((inout UsageSnapshotCacheMetadata) -> Void) -> Void)? = nil
    ) {
        self.loadSnapshot = loadSnapshot
        self.saveSnapshot = saveSnapshot
        self.loadMetadataValue = loadMetadata
        self.saveMetadataValue = saveMetadata
        self.updateMetadataValue = updateMetadata ?? { update in
            var metadata = loadMetadata()
            update(&metadata)
            saveMetadata(metadata)
        }
    }

    func loadCodexSnapshot() -> UsageSnapshot? {
        loadSnapshot()
    }

    func saveCodexSnapshot(_ snapshot: UsageSnapshot) {
        saveSnapshot(snapshot)
    }

    func loadMetadata() -> UsageSnapshotCacheMetadata {
        loadMetadataValue()
    }

    func recordSuccess(at date: Date = Date()) {
        updateMetadataValue { metadata in
            metadata.lastSuccessfulRefreshAt = date
            metadata.lastFailureMessage = nil
        }
    }

    func recordFailure(_ message: String, at date: Date = Date()) {
        updateMetadataValue { metadata in
            metadata.lastFailureAt = date
            metadata.lastFailureMessage = message
        }
    }

    static var isAppGroupAvailable: Bool {
        UserDefaults(suiteName: appGroupIdentifier) != nil
    }

    private static func loadFromDefaults() -> UsageSnapshot? {
        storageQueue.sync {
            guard let data = defaults.data(forKey: codexSnapshotKey) else {
                return nil
            }
            return try? JSONDecoder().decode(UsageSnapshot.self, from: data)
        }
    }

    private static func saveToDefaults(_ snapshot: UsageSnapshot) {
        guard let data = try? JSONEncoder().encode(snapshot) else {
            return
        }
        storageQueue.sync {
            defaults.set(data, forKey: codexSnapshotKey)
        }
    }

    private static func loadMetadataFromDefaults() -> UsageSnapshotCacheMetadata {
        storageQueue.sync {
            guard let data = defaults.data(forKey: codexMetadataKey),
                  let metadata = try? JSONDecoder().decode(UsageSnapshotCacheMetadata.self, from: data) else {
                return UsageSnapshotCacheMetadata()
            }
            return metadata
        }
    }

    private static func saveMetadataToDefaults(_ metadata: UsageSnapshotCacheMetadata) {
        guard let data = try? JSONEncoder().encode(metadata) else {
            return
        }
        storageQueue.sync {
            defaults.set(data, forKey: codexMetadataKey)
        }
    }

    private static func updateMetadataInDefaults(_ update: (inout UsageSnapshotCacheMetadata) -> Void) {
        storageQueue.sync {
            var metadata: UsageSnapshotCacheMetadata
            if let data = defaults.data(forKey: codexMetadataKey),
               let decoded = try? JSONDecoder().decode(UsageSnapshotCacheMetadata.self, from: data) {
                metadata = decoded
            } else {
                metadata = UsageSnapshotCacheMetadata()
            }

            update(&metadata)

            guard let data = try? JSONEncoder().encode(metadata) else {
                return
            }
            defaults.set(data, forKey: codexMetadataKey)
        }
    }

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }

    private static let storageQueue = DispatchQueue(label: "quotapulse.usage-snapshot-cache")
}

struct UsageSnapshotCacheMetadata: Codable, Equatable {
    var lastSuccessfulRefreshAt: Date?
    var lastFailureAt: Date?
    var lastFailureMessage: String?

    var isStale: Bool {
        guard let lastSuccessfulRefreshAt else {
            return false
        }
        return Date().timeIntervalSince(lastSuccessfulRefreshAt) > 30 * 60
    }
}
