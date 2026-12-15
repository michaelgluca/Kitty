import SafetyServices
import SwiftUI

/// Settings > Support Kitty G: an optional tip towards the Apple developer fee.
///
/// Reached only from Settings, never prompted, never shown on a safety screen, and
/// nothing in the app changes whether or not a tip is left. See ADR-0015.
struct SupportScreen: View {

    @State private var model: SupportModel

    init(tips: any Tipping) {
        _model = State(initialValue: SupportModel(tips: tips))
    }

    var body: some View {
        Form {
            Section {
                Text(SupportCopy.intro)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Section {
                options
            } header: {
                Text(SupportCopy.optionsHeader)
            } footer: {
                Text(SupportCopy.privacyNote)
            }

            if let result = model.result {
                Section {
                    Text(SupportCopy.message(for: result))
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("support.result")
                }
            }
        }
        .navigationTitle(Text(SupportCopy.title))
        .task { await model.load() }
        .onChange(of: model.result) { _, result in
            // VoiceOver users hear what happened to the tip without hunting for the
            // new row, which appears below the button they are on.
            if let result {
                AccessibilityNotification.Announcement(SupportCopy.message(for: result)).post()
            }
        }
    }

    @ViewBuilder
    private var options: some View {
        switch model.state {
        case .idle, .loading:
            HStack(spacing: Design.Space.tight) {
                ProgressView()
                Text(SupportCopy.loading).foregroundStyle(.secondary)
            }
            .accessibilityElement(children: .combine)
        case .unavailable:
            Text(SupportCopy.unavailable)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("support.unavailable")
            Button {
                Task { await model.load() }
            } label: {
                Text(SupportCopy.retry).frame(minHeight: Design.minimumTapTarget)
            }
            .accessibilityIdentifier("support.retry")
        case let .ready(tips):
            ForEach(tips) { tip in
                TipRow(option: tip, isBuying: model.inFlight == tip.id) {
                    Task { await model.tip(tip) }
                }
                .disabled(model.inFlight != nil)
            }
        }
    }
}

private struct TipRow: View {

    let option: TipOption
    let isBuying: Bool
    let action: () -> Void

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Button(action: action) {
            (Design.adaptiveStack(at: typeSize)) {
                Label {
                    Text(option.displayName)
                } icon: {
                    Image(systemName: "cup.and.saucer.fill")
                }
                .foregroundStyle(.primary)
                Design.adaptiveSpacer(at: typeSize)
                if isBuying {
                    ProgressView()
                } else {
                    Text(option.displayPrice)
                        .font(.body.weight(.semibold))
                        .monospacedDigit()
                }
            }
            .frame(minHeight: Design.minimumTapTarget)
            .contentShape(Rectangle())
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(SupportCopy.accessibilityLabel(for: option)))
        .accessibilityAddTraits(.isButton)
        .accessibilityIdentifier("support.tip.\(option.id)")
    }
}
