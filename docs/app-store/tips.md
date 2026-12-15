# The three optional tips

Create each in App Store Connect > In-App Purchases as a **Consumable**. The product IDs must match
`TipProducts.ids` in `App/Kitty/StoreKitTipping.swift` exactly; the names and prices below match
`Config/Tips.storekit`, so what the simulator shows is what the App Store will show.

| Reference name | Product ID | Display name | Price (UK) |
| --- | --- | --- | --- |
| Tip small | `kittyg.tip.small` | Small coffee | £0.99 |
| Tip medium | `kittyg.tip.medium` | Large coffee | £2.99 |
| Tip large | `kittyg.tip.large` | Coffee and cake | £4.99 |

**Descriptions** (55 characters max each)

| Product ID | Description |
| --- | --- |
| `kittyg.tip.small` | A small thank you towards the Apple developer fee. |
| `kittyg.tip.medium` | A thank you towards the Apple developer fee. |
| `kittyg.tip.large` | A generous thank you towards the Apple developer fee. |

**Family Sharing:** off. Consumables cannot be shared anyway.

**Availability:** the same countries as the app.

**Tax category:** leave as the app's default.

**Review information:** see [review-notes.md](review-notes.md). Each tip needs a review screenshot
before it can be submitted. Submit the three tips together with the first version of the app, from
the version page's In-App Purchases section, or App Review will not see them.

Before any of this works, the Paid Apps Agreement must be active, with banking and tax details
complete. Until then the support screen says tips cannot be loaded, and the rest of the app is
unaffected.

**To take the review screenshot:** in Xcode choose Product > Scheme > Edit Scheme > Run > Options >
StoreKit Configuration > `Tips.storekit`, run on an iPhone simulator, and open Settings > Support
Kitty G.
