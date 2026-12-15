# Launch checklist

What stands between `main` and the App Store, in the order to do it. Items marked **(maintainer)**
need the maintainer's own accounts, devices or judgement and cannot be done from the repository.

The submission material itself (listing text, privacy answers, age rating, review notes, tips,
privacy policy and support page) is drafted in [docs/app-store](app-store/README.md).

## 1. Before the first build

- [ ] **(maintainer) Choose the bundle identifier.** It is still the placeholder
      `uk.co.example.safety` in `Config/Shared.xcconfig` and `Local.xcconfig.example`, and the UI test
      target uses `uk.co.example.safety.uitests` in the project file. Use a reverse-DNS name on a
      domain you control. It can never be changed once the app is on the App Store, and per ADR-0009
      it should not contain the app's name. Set it in `Local.xcconfig` for your own builds, and
      consider committing it to `Config/Shared.xcconfig` so every build uses it.
- [ ] **(maintainer) App icon artwork.** `App/Kitty/Assets.xcassets/AppIcon.appiconset` has three
      empty 1024 x 1024 slots: default, dark and tinted. App Store validation rejects a build without
      at least the default. Per TRADEMARK.md and the safety reasoning in the README, it should not look
      like another app's icon.
- [ ] **(maintainer) Version.** `MARKETING_VERSION` is 1.0.0 and `CURRENT_PROJECT_VERSION` is 1 in
      `Config/Shared.xcconfig`. Raise the build number for every upload.

## 2. Apple accounts

- [ ] **(maintainer) Apple Developer Program membership** active, and the team ID in `Local.xcconfig`.
- [ ] **(maintainer) Register the bundle identifier** and create the app record in App Store Connect
      under the chosen name ([listing.md](app-store/listing.md)).
- [ ] **(maintainer) Paid Apps Agreement**, banking and tax details. Needed for tips only; the app
      itself is free. Without it the support screen says tips cannot be loaded and nothing else
      changes.
- [ ] **(maintainer) Small Business Program.** Enrol so Apple's commission on tips is 15%, not 30%.
- [ ] **(maintainer) Create the three tips** as Consumables ([tips.md](app-store/tips.md)).

## 3. Web pages

- [ ] **(maintainer) Publish the privacy policy and support page** from
      [privacy-policy.md](app-store/privacy-policy.md) and [support.md](app-store/support.md), with a
      support email address you are willing to publish, and fill in the two placeholders in square
      brackets. The simplest route with no running cost: the repository is public, so the two files'
      own pages on GitHub can be read by anyone without signing in, and their addresses can be used
      as the Privacy Policy URL and Support URL as they are. If the code is moving to a new
      repository, do that first, because the addresses change with it. The app also shows the
      policy itself, under Settings > About > Privacy, as Guideline 5.1.1 requires.

## 4. Content and links

- [ ] **(maintainer) Re-check the seven hand-verified links** in `docs/url-allowlist.txt` in a browser
      and update their dates before about **27 December 2026**, when the weekly link check starts
      failing them. Re-check them again within 90 days of each release.
- [ ] **(maintainer) Content review.** Follow the Content section of
      [release-checklist.md](release-checklist.md): recheck dated law changes and set `reviewedOn` in
      the content pack. A test fails once the pack has gone a year without review.

## 5. Checks on a real iPhone

- [ ] **(maintainer)** Every step in [release-checklist.md](release-checklist.md), on the build that
      will be submitted. This is the only place sending a real alert, the contact picker, Core
      Location, MapKit, VoiceOver, AX5 text size and the app switcher cover are proven.
- [ ] **(maintainer)** Buy each tip once in TestFlight (sandbox purchases are free) and check the
      thank you message, that a cancelled purchase says nothing, and that nothing in the app changes.

## 6. Submission

- [ ] Green CI on the commit being submitted: guards, Linux package tests, and the macOS job (package
      tests, app build, UI tests).
- [ ] **(maintainer)** Archive in Xcode, generate the privacy report and check it matches
      [privacy-label.md](app-store/privacy-label.md), then upload.
- [ ] **(maintainer)** Screenshots ([screenshots.md](app-store/screenshots.md)).
- [ ] **(maintainer)** Fill in App Privacy, age rating (decide 13+ or 16+, see
      [age-rating.md](app-store/age-rating.md)), listing, review notes, availability (United Kingdom)
      and price (free).
- [ ] **(maintainer)** Attach the three tips to the version and submit for review.
- [ ] **(maintainer)** Choose manual release, so the app goes live when you say.

## 7. When it goes live

- [ ] Move the `[Unreleased]` section of `CHANGELOG.md` under `[1.0.0]` with the release date.
- [ ] If the code moves to a new repository: update the clone URL in `README.md`, re-enable the
      scheduled Guards workflow (GitHub switches off scheduled workflows in a repository with no
      recent activity), and add the support and privacy page addresses to the README.
