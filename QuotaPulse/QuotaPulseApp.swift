//
//  QuotaPulseApp.swift
//  QuotaPulse
//
//  Created by Codex on 2026/6/22.
//

import SwiftUI

@main
struct QuotaPulseApp: App {
    init() {
        PhoneWatchSyncService.shared.activate()
        QuotaPulseQuotaNotifier.shared.requestAuthorizationIfNeeded()
    }

    var body: some Scene {
        WindowGroup {
            PhoneContentView()
        }
    }
}
