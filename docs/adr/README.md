# Architecture Decision Records

One file per decision that a future reader would otherwise have to reverse-engineer. Format:
Status / Context / Decision / Consequences. Facts, file names and the status line may be corrected
in place. A changed decision gets a new ADR that supersedes the old one, and the old one's status
says so.

| ADR | Decision | Status |
|---|---|---|
| [0001](0001-rebuild-over-refactor.md) | Clean rebuild rather than refactor | Accepted |
| [0002](0002-no-backend-and-the-messaging-constraint.md) | No backend, and what that forecloses | Accepted |
| [0003](0003-package-boundaries.md) | Local package boundaries and Android portability | Accepted |
| [0004](0004-keychain-over-swiftdata.md) | Keychain + versioned Codable, not SwiftData | Accepted |
| [0005](0005-snapshot-location-when-in-use.md) | One location snapshot, When In Use only | Accepted |
| [0006](0006-ios-26-deployment-target.md) | Minimum iOS 26 | Accepted |
| [0007](0007-no-third-party-dependencies.md) | Zero dependencies, enforced in CI | Accepted |
| [0008](0008-licence-apache-2.md) | Apache-2.0 plus a separate trade mark policy | Accepted |
| [0009](0009-name-kitty-g.md) | Name "Kitty G" despite the trade mark position | Accepted |
| [0010](0010-face-id-lock.md) | No app lock in v1.0 | Accepted |
| [0011](0011-crime-map.md) | No crime map | Accepted |
| [0012](0012-alert-flow-and-test-mode.md) | The alert flow and Test Mode | Accepted |
| [0013](0013-learn-and-nearby.md) | Learn and Nearby: rights, iPhone features, police stations, refuges | Accepted |
| [0014](0014-help-and-learn-filters.md) | Filtering Get help and Learn: nation, topics and search | Accepted |
| [0015](0015-optional-tips.md) | Optional tips through in-app purchase, never gating anything | Accepted |
