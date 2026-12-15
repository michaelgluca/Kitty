import SafetyContent
import SafetyServices
import SwiftUI

/// The app shell.
///
/// Five tabs, matching the information architecture the dissertation arrived at,
/// with the alert path first rather than buried behind crime reporting. Standard
/// `TabView` is used deliberately: it picks up Liquid Glass automatically and stays
/// correct as the system design evolves, which a hand-rolled bar would not.
///
/// Owns the models the tabs share, so the list edited on one tab is the list
/// the alert uses on another, the nation `Nearby` detects is the one offered to
/// Get help, Learn and Refuges, and the nation the person chooses is the one they
/// all show.
public struct RootView: View {

    private let services: Services
    private let pack: ContentPack?

    @StateObject private var models: RootModels
    @State private var testMode = TestModeSession()

    @Environment(\.scenePhase) private var scenePhase

    /// `region` is where the person's own answer to "are you in the UK?" is kept.
    /// The default remembers nothing and infers nothing, for previews and tests.
    public init(
        services: Services = .unavailable,
        pack: ContentPack?,
        region: any RegionChoosing = InMemoryRegionChoice()
    ) {
        self.services = services
        self.pack = pack
        // An autoclosure: SwiftUI runs it once, for the first body, and never again.
        // This initialiser runs every time the parent redraws, and building the
        // models here directly would read the Keychain each time only to throw the
        // result away.
        _models = StateObject(wrappedValue: RootModels(services: services, region: region))
    }

    public var body: some View {
        TabView {
            Tab { AlertScreen(emergencyNumber: pack?.emergencyNumber) } label: {
                Label { Text("tab.alert", bundle: .module) } icon: { Image(systemName: "exclamationmark.bubble.fill") }
            }
            Tab { HelpScreen(pack: pack) } label: {
                Label { Text("tab.help", bundle: .module) } icon: { Image(systemName: "lifepreserver.fill") }
            }
            Tab { NearbyScreen(pack: pack) } label: {
                Label { Text("tab.nearby", bundle: .module) } icon: { Image(systemName: "map.fill") }
            }
            Tab { LearnScreen(pack: pack) } label: {
                Label { Text("tab.learn", bundle: .module) } icon: { Image(systemName: "book.fill") }
            }
            Tab { SettingsScreen() } label: {
                Label { Text("tab.settings", bundle: .module) } icon: { Image(systemName: "gearshape.fill") }
            }
        }
        .environment(\.services, services)
        // Read from the model, so saying "I am in the UK" shows the 999 button and
        // the UK services at once, with no relaunch.
        .environment(\.regionStance, models.region.stance)
        .environment(models.region)
        .environment(models.contacts)
        .environment(models.alert)
        .environment(models.nearby)
        .environment(models.nationPreference)
        .environment(testMode)
        .overlay {
            // The app switcher shows a picture of the app as it was left. Without
            // this it would show trusted contacts' names and numbers to anyone who
            // picks up the phone. Shown whenever the scene is not active, which
            // also covers Control Centre and an incoming call. It is an overlay
            // only: nothing beneath it is rebuilt or dismissed, and the system's
            // own sheets (Messages, the contact picker) are presented above it.
            if scenePhase != .active { PrivacyCover() }
        }
        .onChange(of: scenePhase) { _, phase in
            testMode.scenePhaseChanged(to: phase)
            if phase == .active {
                // The device region may have been changed in Settings, and a list
                // the device refused while locked may be readable now.
                models.region.refresh()
                models.contacts.reloadIfTemporarilyUnreadable()
            }
        }
    }
}

/// The models the tabs share, built once for the life of the root view.
///
/// An `ObservableObject` only so `@StateObject` can own it: nothing here is
/// published, because each model is `@Observable` and tracked on its own.
@MainActor
final class RootModels: ObservableObject {

    let contacts: ContactsModel
    let alert: AlertModel
    let nearby: NearbyModel
    let nationPreference: NationPreference
    let region: RegionPreference

    init(services: Services, region: any RegionChoosing) {
        // Loaded here, before the first frame, so an alert raised immediately after
        // launch sees the saved list rather than an empty one.
        let contacts = ContactsModel(store: services.contacts, picker: services.picker)
        contacts.load()
        self.contacts = contacts
        alert = AlertModel(services: services, strings: Strings.alert)
        nearby = NearbyModel(services: services)
        // Read before the first frame too, so Get help never flashes all of the UK and
        // then narrows to the saved nation under the person's eyes.
        let nationPreference = NationPreference(store: services.nations)
        nationPreference.load()
        self.nationPreference = nationPreference
        self.region = RegionPreference(store: region)
    }
}

/// What the app switcher and any other inactive moment show in place of the app.
/// Opaque and plain: the app's name, and nothing a person entered.
private struct PrivacyCover: View {
    var body: some View {
        ZStack {
            Rectangle().fill(.background).ignoresSafeArea()
            VStack(spacing: Design.Space.base) {
                Image(systemName: "lock.fill")
                    .font(.largeTitle)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                Text("privacyCover.title", bundle: .module)
                    .font(.title2.weight(.semibold))
            }
        }
        .accessibilityIdentifier("privacy.cover")
    }
}

#Preview("Alert") { RootView(pack: nil) }
#Preview("Alert — AX5") {
    RootView(pack: nil).environment(\.dynamicTypeSize, .accessibility5)
}
