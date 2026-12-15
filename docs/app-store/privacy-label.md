# App Privacy answers

App Store Connect > App Privacy. Answer for what the **developer** collects, which here is nothing.

## Data collection

**Do you or your third-party partners collect data from this app?**

    No, we do not collect data from this app.

The label then reads **Data Not Collected**. This is accurate because:

- There is no server, account, analytics, crash reporter, advertising or third-party SDK. CI fails
  any pull request that adds a networking call or a dependency (ADR-0002, ADR-0007).
- **Location.** Used on the device to put a location into a message the person sends themselves, and
  on the Nearby tab, where Apple's MapKit search, directions and place lookup receive it. Apple
  defines collect as transmitting data off the device in a way that lets the developer or its
  third-party partners access it beyond serving the request in real time, and its App Privacy page
  names MapKit and says: "You are not responsible for disclosing data collected by Apple." The
  developer never receives the location. The privacy manifest (`App/Kitty/PrivacyInfo.xcprivacy`)
  declares no collected data on the same basis.
- **Trusted contacts.** Picked through the system contact picker, which runs outside the app, and
  stored in the Keychain on this device only. Never sent anywhere.
- **Alert messages.** Composed by the app and sent by the person through Messages. The app never
  sends anything itself.
- **Tips.** Handled entirely by Apple through StoreKit. Payment details are entered outside the app
  and the developer never sees them, which Apple's page says is not collection. The app keeps no
  record of tips and sends none anywhere; the developer sees only App Store Connect's totals, not
  who tipped. So Purchase History is not collected either.

Re-read Apple's current [App Privacy Details page](https://developer.apple.com/support/app-privacy-on-the-app-store/) before each submission, as ADR-0015 asks, in case
the definitions change.

## Tracking

**Does this app track users?** No. `NSPrivacyTracking` is false and there are no tracking domains.

## Required reason APIs

Already declared in the privacy manifest: `UserDefaults`, reason `CA92.1` (the person's chosen UK
nation and the "I am in the UK" choice, readable only by this app). Nothing else from Apple's
required reason list is used. Xcode's privacy report (Product > Archive, then right-click the
archive > Generate Privacy Report) should show the same before upload.

## Export compliance

`ITSAppUsesNonExemptEncryption` is `false` in `Info.plist`, so App Store Connect does not ask. The app
uses only the encryption built into iOS.
