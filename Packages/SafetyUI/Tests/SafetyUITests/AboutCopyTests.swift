import Testing

@testable import SafetyUI

@Suite("About and the privacy statement")
struct AboutCopyTests {

    private let keys = [
        "about.header", "about.privacy.row", "about.version", "privacy.title", "privacy.footer",
        "privacy.collected.header", "privacy.collected.body",
        "privacy.contacts.header", "privacy.contacts.body",
        "privacy.location.header", "privacy.location.body",
        "privacy.messages.header", "privacy.messages.body",
        "privacy.tips.header", "privacy.tips.body",
        "privacy.visible.header", "privacy.visible.body",
    ]

    private func part(_ id: String) throws -> AboutCopy.Part {
        try #require(AboutCopy.privacyParts.first { $0.id == id })
    }

    @Test("Every About string has a catalogue entry")
    func everyKeyResolves() {
        for key in keys { expectCatalogueEntry(key) }
    }

    @Test("Every part of the privacy statement has a heading and something to say, and no two share an id")
    func partsAreComplete() {
        let parts = AboutCopy.privacyParts
        #expect(parts.count == 6)
        #expect(Set(parts.map(\.id)).count == parts.count)
        for part in parts {
            #expect(!part.heading.isEmpty)
            #expect(!part.heading.hasPrefix("privacy."))
            #expect(!part.body.hasPrefix("privacy."))
        }
    }

    @Test("The statement opens with what the developer collects, which is nothing")
    func collectsNothing() throws {
        let first = try #require(AboutCopy.privacyParts.first)
        #expect(first.id == "collected")
        #expect(first.body.hasPrefix("Nothing."))
    }

    @Test("The statement says Nearby sends location to Apple, and never to the developer")
    func locationIsHonest() throws {
        let body = try part("location").body
        #expect(body.contains("Apple Maps"))
        #expect(body.contains("goes to Apple"))
        #expect(body.contains("never goes to the developer"))
        #expect(body.contains("never in the background"))
    }

    @Test("The statement says contacts may outlast the app, and how to be sure they are gone")
    func contactsMayOutlastTheApp() throws {
        let body = try part("contacts").body
        #expect(body.contains("may keep them after Kitty G is deleted"))
        #expect(body.contains("remove them"))
        #expect(body.contains("not in iCloud"))
    }

    @Test("The statement never claims the app is hidden")
    func neverClaimsToBeHidden() throws {
        let body = try part("visible").body
        #expect(body.contains("cannot hide itself"))
        #expect(body.contains("purchase history"))
    }

    @Test("The statement says a tip leaves a receipt")
    func tipsLeaveAReceipt() throws {
        let body = try part("tips").body
        #expect(body.contains("receipt"))
        #expect(body.contains("purchase history"))
    }

    @Test("The version line carries the version and the build")
    func versionLine() {
        #expect(AboutCopy.versionLine(version: "1.0.0", build: "7") == "Version 1.0.0 (7)")
    }

    @Test("With no version to show, nothing is shown, never a made-up number")
    func versionLineNeedsBoth() {
        #expect(AboutCopy.versionLine(version: nil, build: "7") == nil)
        #expect(AboutCopy.versionLine(version: "1.0.0", build: nil) == nil)
        #expect(AboutCopy.versionLine(version: "", build: "7") == nil)
        #expect(AboutCopy.versionLine(version: "1.0.0", build: "") == nil)
    }
}
