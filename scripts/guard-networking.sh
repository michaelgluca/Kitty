#!/usr/bin/env bash
# Constraint 1: nothing may transmit to a developer-controlled endpoint.
# MapKit is allowed; it is Apple's, and Apple is not us. See ADR-0002.
#
# This is a text scan, so it cannot prove the absence of networking. It is written
# to catch every route that has a name: the URL loading system, the lower-level
# stacks, the Foundation conveniences that fetch a remote URL, web views, and the
# reflection that would hide any of them.
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=_scan.sh
. scripts/_scan.sh

fail=0

# Everything that compiles into the app, in any language Xcode will build. Only the
# real test targets are left out. An earlier version dropped any path containing
# "/Tests/", so a file at App/Kitty/Tests/Net.swift shipped unscanned.
code=$(git ls-files '*.swift' '*.m' '*.mm' '*.h' '*.c' '*.cpp' \
  | grep -vE '^(Packages/[^/]+/Tests/|UITests/)' || true)
swift=$(printf '%s\n' "$code" | grep -E '\.swift$' || true)
configs=$(git ls-files '*.plist' '*.pbxproj' '*.xcconfig' '*.entitlements' || true)

scan "networking symbol found. There is no backend (ADR-0002) and no direct network layer is permitted." \
  "$code" 'URLSession|URLRequest|dataTask|downloadTask|uploadTask|NSURLConnection|NWConnection|NWListener|NWBrowser|NWPathMonitor|WKWebView|SFSafariViewController|CFSocket|CFStream|CFHTTP|CFNetwork|InputStream\(url|OutputStream\(url|URLSessionConfiguration|NSURLDownload' || fail=1

# Foundation and SwiftUI will fetch a remote URL without any of the names above.
scan "a call that can load a remote URL was found (resourceBytes, lines, AsyncImage). There is no network layer (ADR-0002)." \
  "$code" '\.resourceBytes|[Uu][Rr][Ll][A-Za-z]*\)?\.lines\b|AsyncImage|dataWithContentsOfURL|stringWithContentsOfURL|initWithContentsOfURL' || fail=1

# An initialiser taking `contentsOf:` reads whatever URL it is given, remote included.
# (`append(contentsOf:)` on a collection is unrelated and not matched.) The one permitted
# use is the content pack, which ContentLoader reads from the app bundle. Any other
# use has to be added here deliberately, with a reviewer looking at where its URL
# comes from.
contents_of=$(printf '%s\n' "$code" | grep -vxF 'Packages/SafetyContent/Sources/SafetyContent/ContentLoader.swift' || true)
scan "contentsOf: can fetch a remote URL. Only ContentLoader may use it, for the bundled content pack." \
  "$contents_of" '(\b(Data|NSData|String|NSString|NSDictionary|NSArray|NSMutableData|XMLParser|PropertyListDecoder|UIImage|NSImage)|\.init|\bself)[[:space:]]*\([[:space:]]*contentsOf[[:space:]]*:|contentsOfURL|contentsOf:[[:space:]]*URL\(' || fail=1

# Reflection and dynamic loading would let any of the above be spelled in pieces.
scan "dynamic class or symbol lookup found. It can reach a networking API without naming it." \
  "$code" 'NSClassFromString|NSSelectorFromString|objc_getClass|objc_lookUpClass|dlopen|dlsym|NSProtocolFromString' || fail=1

# Imports, with any attributes in front (@preconcurrency, @_exported, @testable),
# an optional kind (import struct X.Y), and several on one line after a semicolon.
import_prefix='(^|;)[[:space:]]*(@[A-Za-z_]+(\([^)]*\))?[[:space:]]+)*import[[:space:]]+((typealias|struct|class|enum|protocol|let|var|func)[[:space:]]+)?'

scan "a networking framework was imported. There is no network layer (ADR-0002)." \
  "$swift" "${import_prefix}(Network|WebKit|CFNetwork|SafariServices|NetworkExtension|MultipeerConnectivity|BackgroundTasks|CoreBluetooth|GameKit)\\b" || fail=1

scan "a framework whose purpose is developer-side data collection was imported (ADR-0007)." \
  "$swift" "${import_prefix}(CloudKit|MetricKit|CrashReportExtension|AdSupport|AppTrackingTransparency|AdServices|iAd)\\b" || fail=1

scan "a networking or collection framework was imported from Objective-C or C." \
  "$code" '(#[[:space:]]*(import|include)[[:space:]]*<|@import[[:space:]]+)(Network|WebKit|CFNetwork|SafariServices|CloudKit|MetricKit|AdSupport)\b' || fail=1

# An import whose module name sits on the next line gets past every pattern above.
scan "an import statement has no module name on its own line. Write the import on one line." \
  "$swift" '(^|;)[[:space:]]*(@[A-Za-z_]+(\([^)]*\))?[[:space:]]+)*import[[:space:]]*$' || fail=1

scan "App Transport Security exception found." \
  "$configs" 'NSAllowsArbitraryLoads|NSExceptionDomains|NSAllowsLocalNetworking' || fail=1

[ "$fail" -eq 0 ] && echo "OK: no networking layer, no collection frameworks, no ATS exceptions."
exit "$fail"
