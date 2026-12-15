# ADR-0015: Optional tips through in-app purchase

**Status:** Accepted

## Context

Kitty G is free and will stay free, with nothing that costs the maintainer money to keep running: no
backend, no subscription service, no paid infrastructure. The one unavoidable cost is the yearly Apple
Developer Program membership that keeps the app on the App Store. People who find the app useful
should be able to help with that if they want to, without it ever touching the safety features.

Two mechanisms were considered.

- **An external "buy me a coffee" link** opening a donation page in Safari. App Review Guideline
  3.1.1 says apps "may use in-app purchase currencies to enable customers to 'tip' the developer",
  and 3.1.1(a) and 3.1.3 forbid buttons and links to other purchasing methods in every storefront
  except the United States. App Review has applied this to optional tip links even in a free app that
  unlocks nothing: in August 2026 an app with a "Buy Me a Coffee" link on its About page was rejected
  under 3.1.1 and told to use in-app purchase instead
  ([Apple Developer Forums](https://developer.apple.com/forums/thread/844046)). Kitty G ships on the
  UK storefront, where no exception applies. The CMA's proposed UK steering rules were still under
  consultation in December 2026.
- **Consumable in-app purchases ("tip jar")** through StoreKit. This is the route Guideline 3.1.1
  names. Apple takes its commission on each tip (15% under the App Store Small Business Program), but
  there is no running cost: no account to keep, no server and no fee when nobody tips.

## Decision

- **Tips are consumable in-app purchases**, offered only on Settings > Support Kitty G. They are never
  prompted, never shown on a safety screen and unlock nothing. No code reads whether a tip was left.
- **The product IDs live in one place**, `TipProducts.ids` in `App/Kitty/StoreKitTipping.swift`. Names
  and prices come from App Store Connect, so they can be changed there without a release.
- **The store is asked for products only when the person opens the support screen**, never at launch.
- **StoreKit sits behind the `Tipping` protocol** in `SafetyServices`, like every other system
  capability (ADR-0003), so `SafetyUI` and its tests never touch the real store.
- **The screen tells the truth about what a tip leaves behind.** Apple emails a receipt to the Apple
  Account and lists the purchase in its purchase history. For someone whose phone or account may be
  checked by another person, that matters, so the screen says it before they tap.
- **Transactions are finished** as soon as they complete, including ones that complete later through
  Ask to Buy, so the store does not keep handing them back.

## Consequences

- StoreKit talks to Apple, not to the maintainer, in the same way MapKit does (ADR-0002). The app
  still has no networking code of its own and the networking guard still passes.
- The maintainer sees only what App Store Connect reports: counts and proceeds, not who tipped. The
  App Store privacy label should still read Data Not Collected; confirm this against Apple's current
  App Privacy guidance when the label is next submitted.
- Before tips appear, the maintainer must accept the Paid Apps Agreement in App Store Connect, add
  banking and tax details, and create each product in `TipProducts.ids` as a Consumable. Until then
  the screen says tips cannot be loaded and the rest of the app is unaffected.
- If UK rules later allow external links without commission, this can be revisited by a new ADR.
