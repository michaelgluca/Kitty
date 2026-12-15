# ADR-0005 — One location snapshot, When In Use only

**Status:** Accepted

## Context

Given ADR-0002, continuous sharing is impossible without a server. The remaining question was whether
v1.0 should still run background location for a journey feature.

## Decision

v1.0 captures a **single location snapshot** at the moment the user raises an alert, using a one-shot
`CLLocationUpdate` under **When In Use** authorization. No `UIBackgroundModes`. No
`NSLocationAlwaysAndWhenInUseUsageDescription`.

## Consequences

- **When In Use location is the app's only permission.** Nothing else is requested.
- Omitting the Always purpose string entirely is a checkable signal, to App Review and to users, that
  the app *cannot* track them in the background.
- Removes the largest App Review flashpoint for safety apps, the periodic "has been using your
  location in the background" re-prompt, and the whole battery-budget question.
- The location attempt is capped at 3 seconds and **never blocks the alert** — if no fix arrives, the
  message sends saying location is unavailable.
- Reduced accuracy (~5 km) is surfaced honestly as insufficient rather than silently used.
- The snapshot waits, within the 3 seconds, for a reading accurate to about 50 m. If none arrives it
  uses the best usable reading it saw, and the message states how accurate that reading is.
- Failure is never silent, and needs no diagnostics stream to be so: authorisation is checked before
  the attempt, and an attempt that ends with no usable reading produces a message that says location
  is unavailable. `CLLocationUpdate`'s diagnostic flags are not read.
