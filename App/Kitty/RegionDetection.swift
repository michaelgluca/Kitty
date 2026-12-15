import Foundation
import SafetyDomain
import SafetyServices

/// Works out whether to show the UK services layer, using only signals that cost no
/// permission and no network call.
///
/// Deliberately not CoreLocation: knowing which helplines to list is not worth a
/// location prompt, and a user who declines one must not lose the content.
///
/// Nonisolated: it reads only the locale and UserDefaults, both safe from any
/// thread, and `SystemRegionChoice` calls it from outside the main actor.
nonisolated enum RegionDetection {

    static let overrideKey = "region.override"

    /// How an explicit "not in the UK" with no known country is stored. Not a
    /// country code, so it can never be read back as one.
    private static let elsewhereWithoutCountry = "elsewhere"

    static func current(overrideKey key: String = overrideKey) -> RegionStance {
        RegionResolver.resolve(
            RegionSignals(
                deviceRegion: Locale.autoupdatingCurrent.region?.identifier,
                // The App Store storefront would be a useful second signal, but it
                // is read asynchronously and is not wired in. Until it is, the
                // person's own choice below is what corrects a wrong device region.
                storefrontCode: nil,
                userOverride: storedOverride(key: key)
            )
        )
    }

    /// An explicit choice always beats inference. Someone whose phone is set to
    /// `en_US` while they live in London, or who has left the UK, must be able to say so.
    static func storedOverride(key: String = overrideKey) -> RegionStance? {
        guard let raw = UserDefaults.standard.string(forKey: key) else { return nil }
        if raw == "GB" { return .unitedKingdom }
        // An empty string is what earlier builds wrote for "no country known".
        if raw.isEmpty || raw == elsewhereWithoutCountry { return .elsewhere(countryCode: nil) }
        return .elsewhere(countryCode: raw)
    }

    static func setOverride(_ stance: RegionStance?, key: String = overrideKey) {
        switch stance {
        case .none:
            UserDefaults.standard.removeObject(forKey: key)
        case .unitedKingdom:
            UserDefaults.standard.set("GB", forKey: key)
        case let .elsewhere(code):
            let stored = code.flatMap { $0.isEmpty ? nil : $0 } ?? elsewhereWithoutCountry
            UserDefaults.standard.set(stored, forKey: key)
        }
    }
}

/// The person's say over the region, remembered across launches. What Settings and
/// the "I am in the UK" button on the non-UK notice write to.
nonisolated struct SystemRegionChoice: RegionChoosing {

    let key: String

    func current() -> RegionStance { RegionDetection.current(overrideKey: key) }
    func storedChoice() -> RegionStance? { RegionDetection.storedOverride(key: key) }
    func setChoice(_ stance: RegionStance?) { RegionDetection.setOverride(stance, key: key) }

    @MainActor static func live() -> SystemRegionChoice {
        #if DEBUG
        // UI tests keep their own choice, cleared at every launch, so a test that
        // says "I am in the UK" never changes a later test's region or a developer's
        // real choice.
        if UITestSupport.isActive {
            let choice = SystemRegionChoice(key: RegionDetection.overrideKey + ".uitest")
            choice.setChoice(nil)
            return choice
        }
        #endif
        return SystemRegionChoice(key: RegionDetection.overrideKey)
    }
}
