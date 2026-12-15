import Foundation

/// The wording of Settings > About: the privacy statement and the version line.
enum AboutCopy {

    static var header: String { Strings.localized("about.header") }
    static var privacyRow: String { Strings.localized("about.privacy.row") }
    static var privacyTitle: String { Strings.localized("privacy.title") }
    static var privacyFooter: String { Strings.localized("privacy.footer") }

    /// One part of the privacy statement: a heading and what it says.
    struct Part: Identifiable, Equatable {
        let id: String
        let heading: String
        let body: String
    }

    /// The privacy statement, in the order it is read. It says the same as the privacy
    /// policy published for the App Store listing (`docs/app-store/privacy-policy.md`),
    /// so a person can read it with no connection and without leaving the app.
    static var privacyParts: [Part] {
        [
            Part(
                id: "collected",
                heading: Strings.localized("privacy.collected.header"),
                body: Strings.localized("privacy.collected.body")
            ),
            Part(
                id: "contacts",
                heading: Strings.localized("privacy.contacts.header"),
                body: Strings.localized("privacy.contacts.body")
            ),
            Part(
                id: "location",
                heading: Strings.localized("privacy.location.header"),
                body: Strings.localized("privacy.location.body")
            ),
            Part(
                id: "messages",
                heading: Strings.localized("privacy.messages.header"),
                body: Strings.localized("privacy.messages.body")
            ),
            Part(
                id: "tips",
                heading: Strings.localized("privacy.tips.header"),
                body: Strings.localized("privacy.tips.body")
            ),
            Part(
                id: "visible",
                heading: Strings.localized("privacy.visible.header"),
                body: Strings.localized("privacy.visible.body")
            ),
        ]
    }

    /// "Version 1.0.0 (1)", or `nil` when the bundle does not say, as in a preview or a
    /// package test. Nothing is shown then, rather than a made-up number.
    static func versionLine(version: String?, build: String?) -> String? {
        guard let version, !version.isEmpty, let build, !build.isEmpty else { return nil }
        return String(format: Strings.localized("about.version"), version, build)
    }

    /// The version line for the running app.
    static var appVersionLine: String? {
        let info = Bundle.main.infoDictionary
        return versionLine(
            version: info?["CFBundleShortVersionString"] as? String,
            build: info?["CFBundleVersion"] as? String
        )
    }
}
