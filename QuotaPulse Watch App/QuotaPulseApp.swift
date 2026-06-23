//
//  QuotaPulseApp.swift
//  QuotaPulse Watch App
//
//  Created by David Liu on 2026/6/18.
//

import SwiftUI
import WatchKit

@main
struct QuotaPulse_Watch_AppApp: App {
    @WKApplicationDelegateAdaptor(QuotaPulseBackgroundCoordinator.self) private var backgroundCoordinator

    init() {
        PhoneWatchSyncService.shared.activate()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
