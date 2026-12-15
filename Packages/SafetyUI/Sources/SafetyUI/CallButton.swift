import SafetyDomain
import SwiftUI

/// A call button. It only reports the tap; it presents nothing itself.
///
/// It used to own its confirmation dialog, one per row. Found on device: with a
/// dialog attached to every row of a List, SwiftUI presented stale state — tapping
/// The Rowan's button produced "Call Rape Crisis Scotland Helpline?", anchored to
/// the wrong row, and each dialog belonged to the PREVIOUS tap. Confirming would
/// have called the wrong service. Presentation now lives in one place, in the
/// screen, driven by data captured at the moment of the tap. See `HelpScreen`.
struct CallButton: View {

    let number: PhoneNumber
    let serviceName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Label {
                Text(String(format: Strings.localized("help.call"), number.raw))
            } icon: {
                Image(systemName: "phone.fill")
            }
            .font(.body.weight(.medium))
            .frame(minHeight: Design.minimumTapTarget, alignment: .leading)
        }
        .buttonStyle(.borderless)
        // The service is part of the label, not only the hint: the VoiceOver rotor
        // lists labels alone, and several rows of a bare "Call 0808..." cannot be
        // told apart there.
        .accessibilityLabel(Text(String(format: Strings.localized("help.call.named"), serviceName, number.raw)))
        // The visible title, so the button can still be found by the words on it.
        .accessibilityIdentifier(String(format: Strings.localized("help.call"), number.raw))
    }
}

/// Shown when the app does not believe the user is in the UK.
///
/// Informational, not a gate. The alert and trusted-contact features work anywhere,
/// so blocking the app would remove working functionality to make a point about
/// content that is merely not applicable.
struct NonUKNotice: View {

    // Optional: returns nil rather than crashing when no preference is supplied, such
    // as in a preview. Without one the notice is shown with no button.
    @Environment(RegionPreference.self) private var preference: RegionPreference?

    var body: some View {
        VStack(alignment: .leading, spacing: Design.Space.tight) {
            VStack(alignment: .leading, spacing: Design.Space.tight) {
                Label {
                    Text("region.notice.title", bundle: .module).font(.headline)
                } icon: {
                    Image(systemName: "globe")
                }
                Text("region.notice.body", bundle: .module)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .accessibilityElement(children: .combine)

            if let preference {
                // The app only infers the region from the device. Someone in the UK
                // whose phone is set to another region says so here, and the 999
                // button and UK services appear at once. Settings can undo it.
                Button {
                    preference.choose(.unitedKingdom)
                } label: {
                    Text("region.notice.setUK", bundle: .module)
                        .frame(minHeight: Design.minimumTapTarget)
                }
                .buttonStyle(.bordered)
                .accessibilityHint(Text("region.notice.setUK.hint", bundle: .module))
                .accessibilityIdentifier("region.notice.setUK")
            }
        }
        .padding(.vertical, Design.Space.tight)
    }
}
