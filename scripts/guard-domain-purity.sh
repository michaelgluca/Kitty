#!/usr/bin/env bash
# ADR-0003: SafetyDomain is the platform-neutral core. It must not import a UI or
# Apple-only framework, because that is what keeps the emergency logic testable
# without a device and the later Kotlin port and watchOS companion cheap.
#
# This static check is fast and needs no toolchain, and it names the framework in
# its message. The Linux job in ci.yml is the other half: it builds and tests the
# package where none of these frameworks exist, which catches anything a pattern
# cannot. It is the rule most easily eroded by one convenient import.
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=_scan.sh
. scripts/_scan.sh

sources=$(git ls-files 'Packages/SafetyDomain/Sources/*.swift' || true)
if [ -z "$sources" ]; then
  echo "OK: no SafetyDomain sources yet."
  exit 0
fi

# Any attributes in front (@preconcurrency, @_exported, @testable), an optional kind
# (import struct SwiftUI.Color), and a second import after a semicolon all count.
# The earlier pattern required the line to start with a bare `import`.
frameworks='SwiftUI|UIKit|AppKit|WatchKit|MapKit|CoreLocation|Contacts|ContactsUI|MessageUI|LocalAuthentication|Security|ActivityKit|WidgetKit|AlarmKit|CloudKit|Combine|StoreKit|Observation|CoreGraphics|QuartzCore|AVFoundation|UserNotifications|Network|WebKit'
forbidden="(^|;)[[:space:]]*(@[A-Za-z_]+(\\([^)]*\\))?[[:space:]]+)*import[[:space:]]+((typealias|struct|class|enum|protocol|let|var|func)[[:space:]]+)?(${frameworks})\\b"
dangling='(^|;)[[:space:]]*(@[A-Za-z_]+(\([^)]*\))?[[:space:]]+)*import[[:space:]]*$'

if ! scan "SafetyDomain imported a UI or Apple-only framework. It must stay platform-neutral (ADR-0003). Convert at the SafetyServices boundary instead." "$sources" "$forbidden"; then
  exit 1
fi

if ! scan "an import in SafetyDomain has no module name on its own line. Write the import on one line so it can be checked." "$sources" "$dangling"; then
  exit 1
fi

echo "OK: SafetyDomain is platform-neutral."
