import Foundation
import SafetyDomain
import Testing

@testable import SafetyUI

@Suite("Nearby copy")
struct NearbyCopyTests {

    @Test("Every state that needs words has real words", arguments: [
        NearbyModel.State.needsPermission, .locationOff, .locationRestricted, .locationApproximate,
        .locating, .noLocation, .searching, .noneFound(searchedMetres: 25_000), .searchFailed,
    ])
    func stateCopy(state: NearbyModel.State) throws {
        let text = try #require(NearbyCopy.message(for: state))
        #expect(text.contains(" "), "Unresolved copy for \(state): \(text)")
    }

    @Test("Updating says the results on screen are from the last search, not where you are now")
    func updating() {
        #expect(NearbyCopy.updating.contains("last search"))
    }

    @Test("Approximate location is called out as not precise enough")
    func approximate() throws {
        #expect(try #require(NearbyCopy.message(for: .locationApproximate)).contains("Precise Location"))
    }

    @Test("A failed search is never described as nothing nearby")
    func failedIsNotNone() throws {
        let failed = try #require(NearbyCopy.message(for: .searchFailed))
        #expect(!failed.contains("No police stations"))
    }

    @Test("Nothing found says how far it looked")
    func noneFoundSaysHowFar() throws {
        let text = try #require(NearbyCopy.message(for: .noneFound(searchedMetres: 25_000)))
        #expect(text.contains(NearbyCopy.distance(25_000)))
    }

    @Test("Road distances follow the locale: miles in the UK, kilometres in France")
    func distanceUnits() {
        #expect(NearbyCopy.distance(1_609.344, locale: Locale(identifier: "en_GB")).contains("mi"))
        #expect(NearbyCopy.distance(1_000, locale: Locale(identifier: "fr_FR")).contains("km"))
    }

    /// Rows after the nearest have no route, so this is the only distance they
    /// show; read as a road distance it would understate the walk.
    @Test("A station's distance says it is in a straight line, not along roads")
    func straightLine() {
        let text = String(format: Strings.localized("nearby.station.distance"), NearbyCopy.distance(640))
        #expect(text.contains("in a straight line"))
        #expect(text.contains(NearbyCopy.distance(640)))
    }

    @Test("Walking time is in minutes")
    func walk() {
        #expect(NearbyCopy.walk(360).contains("6"))
    }

    @Test("Every Nearby key resolves", arguments: [
        "nearby.police.header", "nearby.police.footer.uk", "nearby.police.footer.elsewhere",
        "nearby.retry", "nearby.state.updating", "nearby.station.unnamed", "nearby.station.distance", "nearby.route.walk",
        "nearby.route.unavailable", "nearby.directions", "nearby.directions.hint", "nearby.directionsFailed",
        "nearby.map.label", "nearby.refuges.link", "nearby.refuges.detail",
        "refuges.title", "refuges.why.header", "refuges.nation.header", "refuges.nation.choose",
        "refuges.nation.fromLocation", "refuges.nation.prompt", "refuges.list.header",
    ])
    func keysResolve(key: String) {
        expectCatalogueEntry(key)
    }

    @Test("The front-counter note is the UK wording, with 999, only in the UK")
    func counterNoteWording() {
        #expect(NearbyCopy.counterNote(isUnitedKingdom: true) == Strings.localized("nearby.police.footer.uk"))
        #expect(NearbyCopy.counterNote(isUnitedKingdom: true).contains("999"))
        #expect(NearbyCopy.counterNote(isUnitedKingdom: false) == Strings.localized("nearby.police.footer.elsewhere"))
        #expect(!NearbyCopy.counterNote(isUnitedKingdom: false).contains("999"))
    }

    /// The person who most needs "call 999" is the one for whom no
    /// station was found, the search could not run, or there was no fix — not only
    /// the one looking at a station.
    @Test("The front-counter and 999 note shows whenever a station was looked for, found or not", arguments: [
        NearbyModel.State.found(NearbyModel.Found(
            origin: Coordinate(latitude: 51.5, longitude: -0.12),
            fixedAt: Date(timeIntervalSinceReferenceDate: 0),
            stations: [NearbyPlace(id: "a", name: "A Police Station", coordinate: Coordinate(latitude: 51.51, longitude: -0.12), phone: nil)],
            route: nil
        )),
        .noneFound(searchedMetres: 25_000), .searchFailed, .noLocation,
    ])
    func counterNoteShows(state: NearbyModel.State) {
        #expect(NearbyCopy.showsCounterNote(in: state))
    }

    @Test("A result says when it was found, in the time zone it is given")
    func asOf() throws {
        // 14:05 in London on a winter day, when London is on GMT.
        let date = Date(timeIntervalSince1970: 1_768_485_900)
        let london = try #require(TimeZone(identifier: "Europe/London"))
        let text = NearbyCopy.asOf(date, timeZone: london, locale: Locale(identifier: "en_GB"))
        #expect(text.contains("14:05"))
        #expect(!text.contains("%@"))
    }

    @Test("Asking for permission and progress states carry their own message, not the note", arguments: [
        NearbyModel.State.idle, .needsPermission, .locationOff, .locationRestricted, .locationApproximate, .locating, .searching,
    ])
    func counterNoteHidden(state: NearbyModel.State) {
        #expect(!NearbyCopy.showsCounterNote(in: state))
    }
}
