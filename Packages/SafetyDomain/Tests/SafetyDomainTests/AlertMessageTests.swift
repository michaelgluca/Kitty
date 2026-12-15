import Foundation
import Testing

@testable import SafetyDomain

// The alert message is the single most important thing this app produces. Every
// branch here is a real failure mode, so each one is pinned by a test before the
// implementation exists.

private let strings = AlertStrings(
    header: "I need help.",
    sentAt: "Sent %@",
    locationLink: "Where I am: %@",
    coordinates: "Coordinates: %@",
    locationAccuracy: "Accurate to about %@ m.",
    locationUnavailable: "My location is not available.",
    battery: "Phone battery: %@",
    disclaimer: "Sent by hand from Kitty G. This app does not contact emergency services.",
    testNotice: "TEST — please ignore."
)

private let fixedDate = Date(timeIntervalSince1970: 1_758_900_000)

private func london(accuracy: Double = 12) -> LocationFix {
    LocationFix(
        coordinate: Coordinate(latitude: 51.50853, longitude: -0.12574),
        horizontalAccuracy: accuracy,
        timestamp: fixedDate
    )
}

@Suite("Alert message")
struct AlertMessageTests {

    @Test("Includes a maps link, plain coordinates and battery when a good fix exists")
    func fullMessage() {
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: london(), batteryFraction: 0.42),
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: TimeZone(identifier: "Europe/London")!
        )

        #expect(body.contains("I need help."))
        #expect(body.contains("https://maps.apple.com/?ll=51.50853,-0.12574"))
        // Plain coordinates matter: not every recipient is on an iPhone, and a UK
        // call handler can read numbers out loud.
        #expect(body.contains("51.50853, -0.12574"))
        // Five decimal places read as exact, so the message says how good the fix is.
        #expect(body.contains("Accurate to about 15 m."))
        #expect(body.contains("42%"))
        #expect(body.contains("does not contact emergency services"))
    }

    @Test("Says so plainly when there is no location, rather than omitting it silently")
    func noLocation() {
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: nil, batteryFraction: 0.9),
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: TimeZone(identifier: "Europe/London")!
        )

        #expect(body.contains("My location is not available."))
        #expect(!body.contains("maps.apple.com"))
        #expect(!body.contains("Coordinates:"))
    }

    @Test("Treats a reduced-accuracy fix as no location at all")
    func reducedAccuracyIsNotALocation() {
        // Precise Location off yields readings around 5 km. Sending that as "where I
        // am" would be worse than sending nothing, because it reads as precise.
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: london(accuracy: 5_000), batteryFraction: nil),
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: TimeZone(identifier: "Europe/London")!
        )

        #expect(body.contains("My location is not available."))
        #expect(!body.contains("maps.apple.com"))
    }

    @Test("Treats null island as missing data")
    func nullIslandIsNotALocation() {
        let fix = LocationFix(
            coordinate: Coordinate(latitude: 0, longitude: 0),
            horizontalAccuracy: 5,
            timestamp: fixedDate
        )
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: fix, batteryFraction: nil),
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: TimeZone(identifier: "Europe/London")!
        )

        #expect(body.contains("My location is not available."))
    }

    @Test("Omits the battery line when the level is unknown")
    func noBattery() {
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: london(), batteryFraction: nil),
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: TimeZone(identifier: "Europe/London")!
        )

        #expect(!body.contains("Phone battery"))
    }

    @Test("Formats coordinates with a full stop regardless of the device locale")
    func coordinatesAreLocaleIndependent() {
        // A French or German device formats decimals with a comma. If that reached
        // the maps URL it would produce a broken link, and a comma-separated pair of
        // coordinates is ambiguous to a human reader too.
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: london(), batteryFraction: 0.5),
            strings: strings,
            locale: Locale(identifier: "fr_FR"),
            timeZone: TimeZone(identifier: "Europe/Paris")!
        )

        #expect(body.contains("ll=51.50853,-0.12574"))
        #expect(!body.contains("51,50853"))
    }

    @Test("Produces a link that parses as a URL")
    func linkIsAValidURL() {
        let link = AlertMessageRenderer.mapsLink(for: london().coordinate)
        #expect(URL(string: link) != nil)
        #expect(link.hasPrefix("https://"))
    }

    @Test("Never renders an empty message, even with nothing to report")
    func neverEmpty() {
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: nil, batteryFraction: nil),
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: TimeZone(identifier: "Europe/London")!
        )
        #expect(!body.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
    }

    private func render(_ context: AlertContext) -> String {
        AlertMessageRenderer.render(
            context,
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: TimeZone(identifier: "Europe/London")!
        )
    }

    private func fix(ageInSeconds age: TimeInterval) -> LocationFix {
        LocationFix(
            coordinate: Coordinate(latitude: 51.50853, longitude: -0.12574),
            horizontalAccuracy: 12,
            timestamp: fixedDate.addingTimeInterval(-age)
        )
    }

    @Test("Treats a fix more than two minutes old as no location")
    func staleFixIsNotALocation() {
        // iOS often hands back a cached reading first. An old position sent as
        // "where I am" reads as current, and sends someone to the wrong place.
        let body = render(AlertContext(sentAt: fixedDate, location: fix(ageInSeconds: 121), batteryFraction: nil))
        #expect(body.contains("My location is not available."))
        #expect(!body.contains("maps.apple.com"))
    }

    @Test("A fix exactly two minutes old is still used")
    func twoMinuteBoundary() {
        let body = render(AlertContext(sentAt: fixedDate, location: fix(ageInSeconds: 120), batteryFraction: nil))
        #expect(body.contains("maps.apple.com"))
    }

    @Test("A fix timestamped slightly after sending counts as fresh")
    func clockSkewIsFresh() {
        let body = render(AlertContext(sentAt: fixedDate, location: fix(ageInSeconds: -5), batteryFraction: nil))
        #expect(body.contains("maps.apple.com"))
    }

    @Test("A fix timestamped well into the future is not believed")
    func futureFixIsNotFresh() {
        let ahead = LocationFix(
            coordinate: london().coordinate,
            horizontalAccuracy: 12,
            timestamp: fixedDate.addingTimeInterval(600)
        )
        #expect(!ahead.isFresh(at: fixedDate))
        #expect(AlertContext(sentAt: fixedDate, location: ahead, batteryFraction: nil).usableLocation == nil)
    }

    @Test("States accuracy rounded up, never finer than the reading", arguments: [
        (0.0, 5), (3.2, 5), (12.0, 15), (40.0, 40), (41.0, 45), (99.0, 100),
        (100.0, 100), (101.0, 150), (640.0, 650), (1_000.0, 1_000),
    ])
    func statedAccuracy(accuracy: Double, metres: Int) {
        #expect(london(accuracy: accuracy).statedAccuracyMetres == metres)
    }

    @Test("An invalid accuracy states nothing")
    func invalidAccuracyStatesNothing() {
        #expect(london(accuracy: -1).statedAccuracyMetres == nil)
        #expect(london(accuracy: .nan).statedAccuracyMetres == nil)
        #expect(london(accuracy: .infinity).statedAccuracyMetres == nil)
    }

    @Test("A coarse but usable fix says how coarse it is")
    func coarseFixSaysSo() {
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: london(accuracy: 870), batteryFraction: nil),
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: .gmt
        )
        #expect(body.contains("Accurate to about 900 m."))
    }

    @Test("No accuracy line when there is no location")
    func noAccuracyWithoutLocation() {
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: nil, batteryFraction: nil),
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: .gmt
        )
        #expect(!body.contains("Accurate to"))
    }

    @Test("A battery reading out of range is clamped, and one that is not a number is left out", arguments: [
        (-1.0, "0%"), (1.7, "100%"), (0.005, "1%"),
    ])
    func batteryOutOfRange(fraction: Double, shown: String) {
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: nil, batteryFraction: fraction),
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: .gmt
        )
        #expect(body.contains("Phone battery: \(shown)"))
    }

    @Test("A battery reading that is not a number never traps", arguments: [Double.nan, .infinity, -.infinity])
    func batteryNotANumber(fraction: Double) {
        let body = AlertMessageRenderer.render(
            AlertContext(sentAt: fixedDate, location: nil, batteryFraction: fraction),
            strings: strings,
            locale: Locale(identifier: "en_GB"),
            timeZone: .gmt
        )
        #expect(!body.contains("Phone battery"))
        #expect(body.contains("I need help."))
    }

    @Test("usableLocation agrees with what the message says")
    func usableLocationMatchesMessage() {
        let fresh = AlertContext(sentAt: fixedDate, location: fix(ageInSeconds: 10), batteryFraction: nil)
        let stale = AlertContext(sentAt: fixedDate, location: fix(ageInSeconds: 600), batteryFraction: nil)
        let coarse = AlertContext(sentAt: fixedDate, location: london(accuracy: 5_000), batteryFraction: nil)
        #expect(fresh.usableLocation != nil)
        #expect(stale.usableLocation == nil)
        #expect(coarse.usableLocation == nil)
    }

    @Test("A Test Mode message says so on its first line")
    func testNoticeComesFirst() {
        let body = render(AlertContext(sentAt: fixedDate, location: nil, batteryFraction: nil, isTest: true))
        #expect(body.components(separatedBy: "\n").first == "TEST — please ignore.")
    }

    @Test("A real message carries no test notice")
    func realMessageHasNoTestNotice() {
        let body = render(AlertContext(sentAt: fixedDate, location: london(), batteryFraction: 0.5))
        #expect(!body.contains("TEST"))
        #expect(body.components(separatedBy: "\n").first == "I need help.")
    }
}

@Suite("Phone number")
struct PhoneNumberTests {

    @Test("Keeps a leading plus and strips formatting")
    func normalisation() {
        #expect(PhoneNumber("+44 7700 900123")?.dialable == "+447700900123")
        #expect(PhoneNumber("(020) 7946-0018")?.dialable == "02079460018")
    }

    @Test("Rejects empty and implausibly short input")
    func rejectsJunk() {
        #expect(PhoneNumber("") == nil)
        #expect(PhoneNumber("   ") == nil)
        #expect(PhoneNumber("12") == nil)
    }

    @Test("A plus before the first digit counts, wherever it is written", arguments: [
        "(+44) 7700 900001", "( +44 ) 7700 900001", " +44 7700 900001",
    ])
    func plusInsideBrackets(written: String) {
        // Read as a national number starting 44, this would reach nobody.
        #expect(PhoneNumber(written)?.dialable == "+447700900001")
    }

    @Test("A plus after the first digit is formatting, not a prefix")
    func plusAfterDigits() {
        #expect(PhoneNumber("07700+900001")?.dialable == "07700900001")
    }

    @Test("Drops the trunk 0 written after the UK country code", arguments: [
        ("+44 07700 900001", "+447700900001"),
        ("(+44) 07700 900001", "+447700900001"),
        ("0044 07700 900001", "00447700900001"),
    ])
    func trunkZeroAfterCountryCode(written: String, dialable: String) {
        #expect(PhoneNumber(written)?.dialable == dialable)
    }

    @Test("A national number that merely starts 440 is left alone")
    func nationalNumberStarting440() {
        #expect(PhoneNumber("4401 234567")?.dialable == "4401234567")
    }

    @Test("Digits from other scripts are converted to ASCII", arguments: [
        "\u{0660}\u{0667}\u{0667}\u{0660}\u{0660} \u{0669}\u{0660}\u{0660}\u{0660}\u{0660}\u{0661}",
        "\u{FF10}\u{FF17}\u{FF17}\u{FF10}\u{FF10} \u{FF19}\u{FF10}\u{FF10}\u{FF10}\u{FF10}\u{FF11}",
    ])
    func nonASCIIDigits(written: String) throws {
        let number = try #require(PhoneNumber(written))
        #expect(number.dialable == "07700900001")
        #expect(number.callURL?.absoluteString == "tel:07700900001")
    }

    @Test("Characters with a numeric value that are not digits are dropped")
    func numericNonDigits() {
        // A vulgar fraction and a CJK numeral both carry a number, but neither is a
        // digit anyone dials.
        #expect(PhoneNumber("07700 900001\u{00BD}\u{4E94}")?.dialable == "07700900001")
        #expect(PhoneNumber("\u{00BD}\u{4E94}\u{00B2}") == nil)
    }

    @Test("Decoding repairs a number stored by a build that normalised it wrongly")
    func decodingRederives() throws {
        let stored = Data(#"{"raw":"(+44) 07700 900001","dialable":"4407700900001"}"#.utf8)
        let number = try JSONDecoder().decode(PhoneNumber.self, from: stored)
        #expect(number.raw == "(+44) 07700 900001")
        #expect(number.dialable == "+447700900001")
    }

    @Test("Encoding keeps the stored shape, and round-trips")
    func codingRoundTrip() throws {
        let number = try #require(PhoneNumber("+44 7700 900001"))
        let data = try JSONEncoder().encode(number)
        let object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: String])
        #expect(object == ["raw": "+44 7700 900001", "dialable": "+447700900001"])
        #expect(try JSONDecoder().decode(PhoneNumber.self, from: data) == number)
    }

    @Test("A stored number with nothing diallable in it fails to decode")
    func decodingRejectsGarbage() {
        let stored = Data(#"{"raw":"none","dialable":""}"#.utf8)
        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode(PhoneNumber.self, from: stored)
        }
    }

    @Test("Recognises Ofcom's reserved drama range, in national and international form")
    func dramaRange() {
        // These cannot reach a real subscriber, which is what makes Test Mode safe.
        #expect(PhoneNumber("07700 900123")?.isReservedForDrama == true)
        #expect(PhoneNumber("+44 7700 900999")?.isReservedForDrama == true)
        #expect(PhoneNumber("07700 800123")?.isReservedForDrama == false)
        #expect(PhoneNumber("+44 20 7946 0018")?.isReservedForDrama == false)
    }
}

@Suite("Coordinate")
struct CoordinateTests {

    @Test("Rejects out-of-range and null-island coordinates")
    func plausibility() {
        #expect(Coordinate(latitude: 51.5, longitude: -0.12).isPlausible)
        #expect(!Coordinate(latitude: 0, longitude: 0).isPlausible)
        #expect(!Coordinate(latitude: 91, longitude: 0).isPlausible)
        #expect(!Coordinate(latitude: 0, longitude: 181).isPlausible)
    }
}
