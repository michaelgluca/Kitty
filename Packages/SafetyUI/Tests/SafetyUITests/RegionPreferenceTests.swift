import SafetyDomain
import SafetyServices
import Testing

@testable import SafetyUI

@MainActor
@Suite("Region preference")
struct RegionPreferenceTests {

    @Test("With no choice made, the stance is whatever the device suggests")
    func inferred() {
        let uk = RegionPreference(store: InMemoryRegionChoice(inferred: .unitedKingdom))
        #expect(uk.stance == .unitedKingdom)
        #expect(uk.choice == .automatic)

        let abroad = RegionPreference(store: InMemoryRegionChoice(inferred: .elsewhere(countryCode: "US")))
        #expect(abroad.stance == .elsewhere(countryCode: "US"))
        #expect(abroad.choice == .automatic)
    }

    @Test("Saying I am in the UK shows UK services at once, and is remembered")
    func chooseUK() {
        // A phone set to the United States, owned by someone living in London.
        let store = InMemoryRegionChoice(inferred: .elsewhere(countryCode: "US"))
        let preference = RegionPreference(store: store)

        preference.choose(.unitedKingdom)
        #expect(preference.stance.isUnitedKingdom)
        #expect(preference.choice == .unitedKingdom)
        #expect(store.storedChoice() == .unitedKingdom)

        // The 999 button follows the stance the screens read.
        #expect(EmergencyCallPlanner.plan(emergencyNumber: "999", region: preference.stance, testMode: false) != nil)

        // A later launch reads the same store.
        #expect(RegionPreference(store: store).stance.isUnitedKingdom)
    }

    @Test("The choice can be undone, back to what the device suggests")
    func undo() {
        let store = InMemoryRegionChoice(inferred: .elsewhere(countryCode: "US"))
        let preference = RegionPreference(store: store)
        preference.choose(.unitedKingdom)

        preference.choose(.automatic)
        #expect(preference.stance == .elsewhere(countryCode: "US"))
        #expect(preference.choice == .automatic)
        #expect(store.storedChoice() == nil)
    }

    @Test("Someone who has left the UK can say so, whatever the device suggests")
    func chooseElsewhere() {
        let store = InMemoryRegionChoice(inferred: .unitedKingdom)
        let preference = RegionPreference(store: store)

        preference.choose(.elsewhere)
        #expect(!preference.stance.isUnitedKingdom)
        #expect(preference.choice == .elsewhere)
        #expect(EmergencyCallPlanner.plan(emergencyNumber: "999", region: preference.stance, testMode: false) == nil)
    }

    @Test("Refreshing picks up a choice made elsewhere")
    func refresh() {
        let store = InMemoryRegionChoice(inferred: .elsewhere(countryCode: nil))
        let preference = RegionPreference(store: store)
        store.setChoice(.unitedKingdom)
        #expect(!preference.stance.isUnitedKingdom)

        preference.refresh()
        #expect(preference.stance.isUnitedKingdom)
        #expect(preference.choice == .unitedKingdom)
    }
}
