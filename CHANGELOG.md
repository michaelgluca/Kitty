# Changelog

All notable changes to this project are documented here.

The format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this project
adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added
- Settings > About > Privacy: the privacy policy inside the app, readable offline, as App Review
  Guideline 5.1.1 requires. It says that the iPhone may keep trusted contacts after the app is
  deleted, and to remove them first. The app's version is shown under it.
- VoiceOver reads out what happened to a tip.
- CI builds the Release configuration for a device, the one that is archived for the App Store.
- App Store submission material in `docs/app-store`: listing text, privacy label and age rating
  answers, notes for App Review, the three tips, a privacy policy and a support page. The order of
  work before launch, and what needs the maintainer, is in `docs/launch-checklist.md`.
- A house style guard that fails CI on any em-dash in the repository.
- Tests that a second tap while a tip's purchase sheet is showing cannot start a second purchase,
  and that reopening the support screen while tips load does not ask the store twice.
- Settings > Support Kitty G: optional tips through in-app purchase towards the yearly Apple
  developer fee. Nothing is unlocked by a tip, and the screen says that Apple emails a receipt and
  lists the tip in purchase history. See ADR-0015.
- Repository foundations: `.gitignore` as the first commit, Apache-2.0 licence, `NOTICE`,
  trade mark policy, contributing guide, code of conduct and security policy.
- Architecture Decision Records under `docs/adr`.
- CI guards that fail the build on any third-party dependency, any networking symbol, any
  force unwrap in shipping code, `telprompt:`, a hardcoded emergency number, or a reference to a
  known-hostile emergency domain.
- A weekly scheduled check that every outbound URL shipped in the app still resolves.

- Five local Swift packages: `SafetyDomain` (platform-neutral core), `SafetyContent`,
  `SafetyServices`, `SafetyUI` and `SafetyTesting`.
- The app shell: Swift 6 language mode with complete strict concurrency, scene-based life cycle,
  a launch screen, a privacy manifest declaring no collection, and the String Catalog.
- Alert message composition, with 13 tests covering the branches that matter: no location, a
  reduced-accuracy fix, null-island coordinates, a missing battery reading, and locale-independent
  coordinate formatting.
- A UK content pack as structured data, with tests pinning the facts that must not regress:
  Women's Aid has no telephone helpline, the Silent Solution guidance debunks the viral version,
  text-to-999 states its registration requirement, and 18000 is described as a number you call.
- A guard that keeps `SafetyDomain` free of UI and Apple-only frameworks.

- A UK support directory verified against each operator's own page and then
  adversarially re-checked: domestic abuse lines for all four nations, sexual
  violence, victims of crime, Samaritans, and specialist lines for men and for
  LGBT+ people. Numbers are shown the way operators publish them.
- Opening hours that handle evening-only lines and different weekday and weekend
  hours, evaluated in UK time.
- Apple's built-in safety features (Emergency SOS, emergency contacts, Medical ID,
  Check In and Safety Check), with the trade-offs a user must know first.

- UK crime reporting: GOV.UK's reporting page, 101, Crimestoppers, British Transport
  Police and StreetSafe. The app never collects a report itself, and the section is
  withheld entirely outside the UK, as App Store Guideline 1.7 requires.
- Call and Text buttons that work. Text numbers, such as British Transport Police's
  61016, are held apart from voice numbers so they can never be dialled by mistake.
- The call confirmation shows the exact number that will be dialled.
- UI tests for the call confirmation and for the UK-only reporting rule.

- Trusted contacts, chosen with the system picker (no Contacts permission), kept in the Keychain on
  this device only, removable after confirmation and reorderable. 999 and every other emergency or
  service short code are refused as contacts.
- The one-tap alert: a pre-filled Messages sheet to every trusted contact, with the time, a maps link,
  plain coordinates and battery level. It never waits more than three seconds for a location, never
  prompts for permission, never sends a stale location, and says when it could not include one. If
  the phone cannot text, it says so and offers to call each contact instead.
- A 999 button, UK only, that always asks first and explains that the iPhone shares its location
  during the call.
- Test Mode: every alert, call and text goes to Ofcom's reserved drama numbers. It is announced on
  every screen that can call or text, and switches itself off when you leave the app.
- ADR-0012, recording the alert-flow and Test Mode decisions.

- A Learn tab: what the law says about women's rights, topic by topic, with every point marked with
  the UK nations it applies in and links to the official sources; and step-by-step guides to the
  iPhone's built-in safety features, with the trade-offs to know before switching each on.
- A Nearby tab: the nearest police stations on a map, with straight-line distances, a walking route
  to the nearest and walking directions in Apple Maps. Every location and search problem is shown with
  a way forward, and the note that front counters keep limited hours, with 999 in the UK, shows
  whether or not a station is found. Results are searched again when they are more than 5 minutes
  old and the tab is opened or the app is reopened; an old result is marked as updating and is never
  shown as current. Welsh-named and PSNI-named stations are found; museums, former or closed stations
  and police boxes are not shown as stations.
- Women's refuges: the services that can place you in a refuge in England, Wales, Scotland or Northern
  Ireland. Refuge addresses are never shown, because they are kept confidential for residents' safety.
- ADR-0013.
- Get help and Learn can be narrowed to where you are (England, Wales, Scotland or Northern
  Ireland) and to what is happening, with eight topics, and searched offline. The ways to reach
  999 are never filtered, a line always says what is being shown with a Clear button, and a
  search that finds nothing says so, suggesting All of the UK when a nation is chosen. Search
  finds help by the words people use as well as the words on each entry ("domestic violence"
  finds every domestic abuse helpline), and searches every point of a rights topic ("Clare's Law",
  "coercive control"). The nation you choose is remembered on this device and
  shared with the refuges list. It is never chosen for you: a nation found from your location is
  offered, not applied.
- Rights topics show the points for your nation first, with the rest under "Different elsewhere
  in the UK".
- Every service, reporting route and rights topic is tagged with the topics it covers (content
  pack version 6). The full tag table is pinned by a test.
- ADR-0014.

### Fixed
- Em-dashes removed from the app's text, the content pack, the docs and the code.
- Call buttons on the help screen did not place calls: the real dialler had not
  been wired in, so every tap reported that the call could not start.
- 101 could not be called: phone numbers required at least five digits.
- Someone in the UK whose phone is set to another region had no 999 button and no way to get one.
  The non-UK notice now has an "I am in the UK" button, and Settings can change or undo the choice.
  Jersey, Guernsey and the Isle of Man are treated as the UK.
- Trusted contact numbers written as "(+44) 7700 900001" or "+44 07700 900001" were saved in a form
  that would not connect. Both are now stored correctly, non-ASCII digits are converted, and
  contacts saved earlier are repaired when loaded.
- The alert message now says how accurate the location is, and the app waits within its 3 second
  limit for a better reading instead of sending the first one.
- A contact list the Keychain could not read for a temporary reason was offered the same "start a
  new list" reset as a damaged one. Temporary failures now retry, and the reset is offered only
  for damaged data.
- The app switcher no longer shows trusted contacts: the app is covered whenever it is not active.
- The Test Mode banner now appears on Refuges, "Open now" updates while a screen stays open, Nearby
  shows when its results were found, and opening hours carry a bank holiday caveat.
- Safety-critical text is no longer orange or green on its own; only the icon is coloured.
- The README, the location permission text and the privacy manifest now say that Nearby sends your
  location to Apple Maps. Nothing is sent to the developer.
- The networking, dependency, domain purity and safety rule guards could each be bypassed. They
  are stricter, a guard for user-facing string literals is added, and SafetyDomain, SafetyContent
  and SafetyServices are now built and tested on Linux in CI.
- Content: domestic abuse protection orders are described as available across England and Wales,
  and the Migrant Victims of Domestic Abuse Concession is named by its current name. A test fails
  once the content pack has gone a year without review.
- Numbers a rights topic names (the Forced Marriage Unit, the NSPCC FGM helpline, the Housing
  Executive and the Labour Relations Agency) are now buttons that call, behind the usual
  confirmation.
- Search no longer returns every "women" service for "men", and finds "cyberflashing" from
  "cyber flashing".
- Project docs brought up to date: the transmission rule now covers Apple Maps and App Store tips,
  a rule records that the app stays free with no running costs, ADR-0008, ADR-0010 and ADR-0011 are
  closed, the README test command and feature list match the app, and device-only checks move to
  the release checklist.
- Content: the Acas time limit for most claims is 6 months minus 1 day since 1 October 2026, with
  the old limit for problems before that date, as Acas states.

### Notes
- This is a rebuild. The 2023 MSc dissertation proof of concept is preserved on the
  `archive/dissertation-2023` branch and is not the basis of this history. See ADR-0001.
