//
//  SetupGuideView.swift
//  QuotaPulse Watch App
//
//  Created by Codex on 2026/6/22.
//

import SwiftUI

struct SetupGuideView: View {
    let finish: () -> Void

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width

            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Setup")
                            .font(.headline)
                        Text("Connect QuotaPulse to the Mac backend.")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        SetupStepView(
                            number: "setup.step.1.number",
                            title: "setup.step.1.title",
                            detail: "setup.step.1.detail"
                        )
                        SetupStepView(
                            number: "setup.step.2.number",
                            title: "setup.step.2.title",
                            detail: "setup.step.2.detail"
                        )
                        SetupStepView(
                            number: "setup.step.3.number",
                            title: "setup.step.3.title",
                            detail: "setup.step.3.detail"
                        )
                    }

                    NavigationLink {
                        BackendSettingsView()
                    } label: {
                        Label("Open Settings", systemImage: "gearshape.fill")
                            .frame(maxWidth: .infinity, minHeight: 42)
                    }

                    Button {
                        finish()
                    } label: {
                        Label("Done", systemImage: "checkmark.circle.fill")
                            .frame(maxWidth: .infinity, minHeight: 42)
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(width: contentWidth(for: width), alignment: .leading)
                .padding(.horizontal, horizontalPadding(for: width))
                .padding(.vertical, 16)
                .frame(maxWidth: .infinity, alignment: .center)
            }
        }
        .navigationTitle("QuotaPulse")
    }

    private func horizontalPadding(for width: CGFloat) -> CGFloat {
        #if os(iOS)
        return AdaptivePhoneLayout.horizontalPadding(for: width)
        #else
        return 2
        #endif
    }

    private func contentWidth(for width: CGFloat) -> CGFloat {
        #if os(iOS)
        return AdaptivePhoneLayout.contentWidth(for: width)
        #else
        return max(width - horizontalPadding(for: width) * 2, 0)
        #endif
    }
}

private struct SetupStepView: View {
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
                .fixedSize()

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption.weight(.semibold))
                    .fixedSize(horizontal: false, vertical: true)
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
        SetupGuideView {}
    }
}
