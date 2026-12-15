# Notes for App Review

## App Review Information

**Sign-in required:** No. There is no account of any kind.

**Contact information:** the maintainer's own name, phone and email, entered in App Store Connect.
Not stored in this repository.

**Notes** (paste as written)

```
Kitty G is a free UK personal safety app. It has no account, no server and no third-party SDKs. It never contacts anyone by itself: every call and every message needs the person's own tap, and messages are sent by the person from the system Messages composer.

HOW TO TRY IT SAFELY
Please turn on Test Mode first: Settings > Test Mode. While it is on, every alert, call and text goes to Ofcom's reserved drama numbers (07700 900xxx), which cannot reach anyone, and a banner says so on every screen that can call or text. Test Mode switches itself off when the app is left.

IF YOUR DEVICE REGION IS NOT THE UNITED KINGDOM
The 999 button, UK crime reporting and refuge services are shown only in the UK (Guideline 1.7). On a device set to another region, the Alert tab says "Written for the UK" and offers "I am in the UK". Tap it, or choose Settings > UK services > I am in the UK, to see the full app.

WHAT TO TRY
1. Alert tab: tap Add a trusted contact, then Add from Contacts (the system contact picker, so the app needs no Contacts permission). Then tap Alert my contacts. A Messages sheet opens with the time, battery level and location. With Test Mode on, it is addressed to a drama number.
2. Alert tab: the 999 button always asks for confirmation first. With Test Mode on it dials 07700 900999, not 999. Please do not test it with Test Mode off.
3. Get help: UK helplines with opening hours, and Call buttons behind a confirmation that shows the exact number.
4. Learn: rights by UK nation, and guides to iPhone safety features.
5. Nearby: nearest police stations using Apple Maps. Needs location and a connection.
6. Settings > Support Kitty G: optional consumable tips. They unlock nothing.

PRIVACY POLICY IN THE APP (Guideline 5.1.1)
Settings > About > Privacy shows the privacy policy as text, so it can be read offline.

PERMISSIONS
Location When In Use is the only permission, asked for in context, never at launch. The app works without it and the alert says when location is unavailable. There are no background modes.

CRIME REPORTING (Guideline 1.7)
The app does not collect reports. It links to the official routes (GOV.UK, 101, Crimestoppers, British Transport Police, StreetSafe), all UK services, and hides them outside the UK.

The code is open source under Apache 2.0.
```

**Attachment:** optional. A short screen recording of an alert in Test Mode helps if App Review
asks how the alert works, since a simulator cannot send texts.

## In-app purchase review notes

Use the same text for each of the three tips:

```
An optional tip towards the yearly Apple developer fee, offered only on Settings > Support Kitty G. It is a consumable that unlocks nothing; every part of the app works the same with or without a tip. The screen says before purchase that Apple emails a receipt and lists the tip in purchase history.
```

**Review screenshot** for each tip: a screenshot of Settings > Support Kitty G showing the three
tips, taken in the simulator with `Config/Tips.storekit` selected (see [tips.md](tips.md)).

## Things App Review has asked similar apps about

- **Guideline 5.1.1 (location purpose string):** the string in `Info.plist` says what location is for
  and that Nearby sends it to Apple Maps. If App Review asks for an example, point to the alert.
- **Guideline 2.5.4 / background location:** there is none. `NSLocationAlwaysAndWhenInUseUsageDescription`
  is deliberately absent (ADR-0005).
- **Guideline 1.4 (physical harm) and emergency claims:** the app never claims to contact the
  emergency services itself. The description ends with "Kitty G is not an emergency service".
- **Guideline 3.1.1 (tips):** tips go through in-app purchase, with no external payment links
  (ADR-0015).
