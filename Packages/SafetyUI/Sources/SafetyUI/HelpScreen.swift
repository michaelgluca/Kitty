import SafetyContent
import SafetyDomain
import SafetyServices
import SwiftUI

/// Support services and the ways to reach 999.
///
/// Entirely offline: the content pack is bundled, so this screen works with no
/// signal, no permission and no network. That is the point — it is the part of the
/// app most likely to be needed when everything else has failed.
///
/// Everything below the 999 routes can be narrowed by nation, topic and search
/// (ADR-0014). The 999 routes and the Test Mode banner never are.
///
/// `RootView` must inject the `NationPreference` and `NearbyModel` this screen reads
/// from the Environment.
public struct HelpScreen: View {

    @Environment(\.services) private var services
    @Environment(\.regionStance) private var region
    @Environment(NationPreference.self) private var nationPreference
    @Environment(NearbyModel.self) private var nearby

    @State private var filter = ScreenFilter()

    private let pack: ContentPack?

    public init(pack: ContentPack?) {
        self.pack = pack
    }

    /// What the filter leaves. `nil` only without a pack.
    private var content: HelpContent? {
        pack.map {
            HelpContent(pack: $0, region: region, criteria: filter.criteria(nation: nationPreference.nation), topicTerms: TopicCopy.searchTerms)
        }
    }

    public var body: some View {
        let content = self.content
        NavigationStack {
            ServiceContactHost { contact in
                List {
                    contact.testModeBanner

                    if !region.isUnitedKingdom {
                        Section { NonUKNotice() }
                    }

                    if let content {
                        HelpSections(
                            content: content, nationPreference: nationPreference,
                            detected: nearby.detectedNation, filter: filter,
                            time: services.time, contact: contact
                        )
                    } else {
                        ContentUnavailableNotice(titleKey: "help.unavailable.title", bodyKey: "help.unavailable.body")
                    }
                }
            }
            .navigationTitle(Text("help.title", bundle: .module))
            .filterSearchable(text: $filter.query)
            .announcesResultCount(content?.resultCount ?? 0)
        }
    }
}

/// The 999 routes, the filter, and everything the filter can narrow. Extracted so
/// `HelpScreen.body` reads as one screen; the 999 routes still come first and outside
/// the filter, exactly as `HelpScreen`'s own doc comment promises.
private struct HelpSections: View {

    let content: HelpContent
    let nationPreference: NationPreference
    let detected: Nation?
    let filter: ScreenFilter
    let time: any TimeSource
    let contact: ServiceContact

    var body: some View {
        // First, and outside the filter: whatever is chosen or typed below, every way
        // to reach 999 stays on screen.
        Section {
            ForEach(content.emergencyRoutes) { EmergencyRouteRow(route: $0) }
        } header: {
            Text("help.section.emergency", bundle: .module)
        }

        FilterSection(preference: nationPreference, detected: detected, filter: filter)

        if content.hasNoMatches {
            Section { NoMatchesView(scope: .everything, nation: nationPreference.nation) { filter.clear() } }
        }

        if !content.services.isEmpty {
            Section {
                ForEach(content.services) { service in
                    ServiceRow(service: service, time: time, contact: contact)
                }
            } header: {
                Text("help.section.services", bundle: .module)
            }
        }

        // `HelpContent` reads reporting through the gate, never the raw list: outside
        // the UK it is empty and the section does not render at all (Guideline 1.7).
        if !content.reporting.isEmpty {
            Section {
                ForEach(content.reporting) { route in
                    ServiceRow(service: route, time: time, contact: contact)
                }
            } header: {
                Text("help.section.reporting", bundle: .module)
            } footer: {
                Text("help.reporting.footer", bundle: .module)
            }
        }

        Section {
            NavigationLink {
                SafetyFeaturesScreen(guides: content.guides)
            } label: {
                Label {
                    Text("help.features.link", bundle: .module)
                } icon: {
                    Image(systemName: "iphone.gen3")
                }
            }
            .accessibilityIdentifier("help.features.link")
        }
    }
}

struct EmergencyRouteRow: View {
    let route: EmergencyRoute

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.tight) {
            Text(route.name).font(.headline)
            Text(route.detail)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            if let prerequisite = route.prerequisite {
                // Rendered prominently rather than as a footnote. Someone who
                // believes they can text 999 without registering will find out at
                // the worst possible moment.
                // Only the icon is coloured. Orange text on a light background is
                // too faint to read, and this is the line that must be read.
                Label {
                    Text(String(format: Strings.localized("help.prerequisite"), prerequisite))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.primary)
                        .fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "exclamationmark.circle.fill")
                        .foregroundStyle(.orange)
                }
                .padding(.top, Design.Space.tight)
            }

            if let link = route.learnMoreURL, let url = URL(string: link) {
                // Opened in the system browser rather than an in-app web view: an
                // unrestricted in-app browser pushes the App Store age rating to 16+.
                Link(destination: url) {
                    Text("help.openWebsite", bundle: .module).font(.subheadline)
                }
                .padding(.top, Design.Space.tight)
            }
        }
        .padding(.vertical, Design.Space.tight)
        .accessibilityElement(children: .combine)
    }
}

struct ServiceRow: View {
    let service: SupportService
    /// The clock, not a time: the status is worked out again each minute for as long
    /// as the row is on screen, so "Open now" cannot outlive closing time.
    let time: any TimeSource
    let contact: ServiceContact
    /// Whether "This service has no phone line." may render when there is no number.
    /// `true` on Get help, where it exists so nobody goes looking for a number
    /// Women's Aid does not have. `false` in the refuge list (`RefugesScreen`):
    /// there every phoneless entry is an `.information` directory or council route
    /// that was never a phone line to begin with, so the same sentence would be
    /// stating a fact about the wrong kind of entry.
    var showsNoPhoneLine = true

    @Environment(\.dynamicTypeSize) private var typeSize

    /// Whether the hours are a fixed weekly schedule. Only then can a bank holiday
    /// make the status wrong, so only then is the caveat shown.
    static func keepsScheduledHours(_ availability: Availability) -> Bool {
        if case .schedule = availability { return true }
        return false
    }

    /// Whether the no-phone line should render for this kind, given whether this list
    /// allows it at all. Extracted from `body` so the rule is testable without
    /// rendering a view.
    static func shouldShowNoPhoneLine(kind: ServiceKind, showsNoPhoneLine: Bool) -> Bool {
        showsNoPhoneLine && kind != .reporting
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.tight) {
            (Design.adaptiveStack(at: typeSize)) {
                Text(service.name)
                    .font(.headline)
                    .fixedSize(horizontal: false, vertical: true)
                Design.adaptiveSpacer(at: typeSize)
                // No badge when the operator does not state its coverage. Showing a
                // nation it has not claimed would be inventing a fact.
                if let coverage = service.coverage {
                    CoverageBadge(coverage: coverage)
                }
            }

            if let audience = service.audience {
                // Shown before the number so nobody calls a line that will turn them
                // away — the National Domestic Abuse Helpline is for women, and the
                // Northern Ireland helpline for over-18s.
                Text(String(format: Strings.localized("help.audience"), audience))
                    .font(.subheadline.weight(.medium))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text(service.summary)
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)

            // Redrawn on the minute. The closure reads the clock itself, so an
            // injected time source is honoured in tests and previews.
            TimelineView(.everyMinute) { _ in
                OpeningStatusLabel(status: service.availability.status(at: time.now))
            }

            if Self.keepsScheduledHours(service.availability) {
                // The schedule knows weekdays and hours, not bank holidays.
                Text("help.status.bankHolidays", bundle: .module)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            if let textNote = service.textNote, service.textNumber != nil {
                Label {
                    Text(textNote).font(.footnote).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "info.circle")
                }
                .foregroundStyle(.secondary)
            }

            if let text = service.textNumber, let number = PhoneNumber(text) {
                TextButton(number: number) { contact.text(number) }
            }

            if let phone = service.phone {
                if let number = PhoneNumber(phone) {
                    CallButton(number: number, serviceName: service.name) { contact.call(number, service.name) }
                } else {
                    // A number exists but could not be read. Saying "no phone line"
                    // here would be false, so say what is true and point elsewhere.
                    Text("help.phoneUnavailable", bundle: .module)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } else if Self.shouldShowNoPhoneLine(kind: service.kind, showsNoPhoneLine: showsNoPhoneLine) {
                // Only where someone might look for a number that does not exist
                // (see `showsNoPhoneLine`); a web-only reporting route needs no telling.
                Text("help.noPhone", bundle: .module)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }

            if let note = service.billingNote {
                // Matters to someone whose abuser checks their phone bill. Only ever
                // shown where the operator itself makes the claim.
                Label {
                    Text(note).font(.footnote).fixedSize(horizontal: false, vertical: true)
                } icon: {
                    Image(systemName: "doc.text.magnifyingglass")
                }
                .foregroundStyle(.secondary)
            }

            if let url = URL(string: service.url) {
                Link(destination: url) {
                    Text("help.openWebsite", bundle: .module).font(.subheadline)
                }
            }

            if let attribution = service.attribution {
                Text(attribution).font(.caption2).foregroundStyle(.tertiary)
            }
        }
        .padding(.vertical, Design.Space.tight)
    }
}

struct OpeningStatusLabel: View {
    let status: OpeningStatus

    var body: some View {
        switch status {
        case .openNow:
            // Never colour alone: the icon and the words carry the meaning too. Only
            // the icon is green; green text on a light background is too faint.
            Label {
                Text("help.status.open", bundle: .module).foregroundStyle(.primary)
            } icon: {
                Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
            }
            .font(.subheadline.weight(.medium))
        case .closedNow:
            Label { Text("help.status.closed", bundle: .module) } icon: { Image(systemName: "moon.fill") }
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
        case .unknown:
            Label { Text("help.status.unknown", bundle: .module) } icon: { Image(systemName: "questionmark.circle") }
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
    }
}

struct CoverageBadge: View {
    let coverage: Coverage

    private var key: String {
        switch coverage {
        case .unitedKingdom: "help.coverage.unitedKingdom"
        case .england: "help.coverage.england"
        case .englandAndWales: "help.coverage.englandAndWales"
        case .wales: "help.coverage.wales"
        case .scotland: "help.coverage.scotland"
        case .northernIreland: "help.coverage.northernIreland"
        case .greatBritain: "help.coverage.greatBritain"
        case .london: "help.coverage.london"
        }
    }

    var body: some View {
        Text(Strings.localized(String.LocalizationValue(key)))
            .font(.caption.weight(.medium))
            .padding(.horizontal, Design.Space.tight)
            .padding(.vertical, 2)
            .background(Capsule().fill(.quaternary))
            .fixedSize()
            .accessibilityLabel(Text(Strings.localized(String.LocalizationValue(key))))
    }
}

