import SwiftUI

/// Settings > About > Privacy: what happens to a person's information, in the app
/// itself.
///
/// App Review Guideline 5.1.1 asks for the privacy policy inside the app as well as
/// on the App Store listing. It is text here, not a link: it has to be readable with
/// no signal, and opening a web page would leave a trace in Safari's history that
/// this app has no business creating.
struct PrivacyScreen: View {

    var body: some View {
        Form {
            ForEach(AboutCopy.privacyParts) { part in
                Section {
                    Text(part.body)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityIdentifier("privacy.\(part.id)")
                } header: {
                    Text(part.heading)
                }
            }
            Section {
                Text(AboutCopy.privacyFooter)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .navigationTitle(Text(AboutCopy.privacyTitle))
    }
}

/// Settings > About: the privacy statement and which version this is.
struct AboutSection: View {

    var body: some View {
        Section {
            NavigationLink {
                PrivacyScreen()
            } label: {
                Label {
                    Text(AboutCopy.privacyRow)
                } icon: {
                    Image(systemName: "hand.raised")
                }
            }
            .accessibilityIdentifier("settings.privacy")
        } header: {
            Text(AboutCopy.header)
        } footer: {
            if let version = AboutCopy.appVersionLine {
                Text(verbatim: version)
                    .accessibilityIdentifier("settings.version")
            }
        }
    }
}
