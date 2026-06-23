//
//  WatchSetupGuideView.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import SwiftUI

struct WatchSetupGuideView: View {
    let finish: () -> Void

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Setup")
                        .font(.headline)
                    Text("Sync quota from the iPhone app.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }

                VStack(alignment: .leading, spacing: 8) {
                    WatchSetupStepView(number: "setup.step.1.number", title: "Open iPhone app", detail: "Configure backend URL and token on iPhone.")
                    WatchSetupStepView(number: "setup.step.2.number", title: "Refresh on iPhone", detail: "The iPhone app sends the latest quota to this watch.")
                    WatchSetupStepView(number: "setup.step.3.number", title: "Keep cached data", detail: "When iPhone is unavailable, the watch shows the last synced result.")
                }

                Button {
                    finish()
                } label: {
                    Label("Done", systemImage: "checkmark.circle.fill")
                        .frame(maxWidth: .infinity, minHeight: 42)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(.vertical, 8)
        }
        .navigationTitle("QuotaPulse")
    }
}

private struct WatchSetupStepView: View {
    let number: LocalizedStringKey
    let title: LocalizedStringKey
    let detail: LocalizedStringKey

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text(number)
                .font(.caption.weight(.bold))
                .foregroundStyle(.black)
                .frame(width: 20, height: 20)
                .background(.cyan, in: Circle())

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

#Preview {
    NavigationStack {
        WatchSetupGuideView {}
    }
}
