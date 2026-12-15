import Observation
import SafetyDomain
import SafetyServices
import SwiftUI

/// Whether the UK services layer is shown, as the screens see it.
///
/// The stance is inferred from the device unless the person has said otherwise. A
/// phone set to another region while its owner lives in the UK would otherwise hide
/// the 999 button, the reporting routes and the refuge services with no way back, so
/// the person's own answer always wins and can always be undone.
@MainActor
@Observable
public final class RegionPreference {

    /// What the Settings control offers.
    public enum Choice: Hashable, Sendable, CaseIterable {
        /// Decide from the device, as if nothing had been chosen.
        case automatic
        case unitedKingdom
        case elsewhere
    }

    /// The stance every screen reads. Changes the moment a choice is made, so the
    /// 999 button appears without a relaunch.
    public private(set) var stance: RegionStance
    /// The person's explicit choice, or `nil` when the stance is inferred.
    public private(set) var explicitChoice: RegionStance?

    private let store: any RegionChoosing

    public init(store: any RegionChoosing) {
        self.store = store
        stance = store.current()
        explicitChoice = store.storedChoice()
    }

    public var choice: Choice {
        switch explicitChoice {
        case .none: .automatic
        case .unitedKingdom?: .unitedKingdom
        case .elsewhere?: .elsewhere
        }
    }

    public func choose(_ choice: Choice) {
        switch choice {
        case .automatic: store.setChoice(nil)
        case .unitedKingdom: store.setChoice(.unitedKingdom)
        case .elsewhere: store.setChoice(.elsewhere(countryCode: nil))
        }
        refresh()
    }

    /// Reads the store again. Called when the app becomes active, because the device
    /// region may have been changed in Settings while it was away.
    public func refresh() {
        stance = store.current()
        explicitChoice = store.storedChoice()
    }
}

/// The Settings control for the region: decide from the device, or say where you are.
/// The way back from "I am in the UK" on the notice, and the way to it for anyone who
/// never saw the notice.
struct RegionSettingsSection: View {

    // Optional: returns nil rather than crashing when no preference is supplied, such
    // as in a preview. Without one there is nothing to choose, so nothing is drawn.
    @Environment(RegionPreference.self) private var preference: RegionPreference?

    var body: some View {
        if let preference {
            Section {
                Picker(selection: Binding(get: { preference.choice }, set: { preference.choose($0) })) {
                    Text("settings.region.automatic", bundle: .module).tag(RegionPreference.Choice.automatic)
                    Text("settings.region.unitedKingdom", bundle: .module).tag(RegionPreference.Choice.unitedKingdom)
                    Text("settings.region.elsewhere", bundle: .module).tag(RegionPreference.Choice.elsewhere)
                } label: {
                    Text("settings.region.label", bundle: .module)
                }
                .accessibilityIdentifier("settings.region")
            } footer: {
                Text("settings.region.footer", bundle: .module)
            }
        }
    }
}
