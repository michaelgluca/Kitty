#!/usr/bin/env bash
# The hard code rules in CONTRIBUTING.md that carry real-world consequences.
#
# Each pattern matches the hazard itself, not prose describing it. An earlier version
# flagged the comment that says "never use telprompt:" and the test that asserts the
# hijacked domain is absent. A guard that cries wolf gets switched off, which is
# worse than having no guard.
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=_scan.sh
. scripts/_scan.sh

fail=0

# Shipping Swift only. SafetyTesting is test infrastructure whose whole job is
# fixtures, and the test targets are tests. Only those real paths are left out: a
# directory that merely happens to be called Tests still ships.
shipping=$(git ls-files '*.swift' | grep -vE '^(Packages/[^/]+/Tests/|UITests/|Packages/SafetyTesting/)' || true)
all=$(git ls-files || true)

# Force unwraps, deliberate crashes and dialling URLs are checked by a small scanner
# that drops comments and string contents first. A plain grep missed `name!.count`
# because it only looked for `)!` and `]!`, and it could not tell a URL from a
# comment describing one. See _swift_rules.py for exactly what is matched.
if [ -n "$shipping" ]; then
  rule_hits=$(printf '%s\n' "$shipping" | tr '\n' '\0' | xargs -0 python3 scripts/_swift_rules.py || true)
  if [ -n "$rule_hits" ]; then
    echo "FAIL: shipping code breaks a hard rule. The 2023 build had 19 force unwraps, several in the emergency send path."
    printf '%s\n' "$rule_hits" | sed 's/^/    /'
    fail=1
  fi
fi

# Only inside a string literal: the URL actually being built, not a comment warning
# against it.
scan 'telprompt: used in a URL. Use tel: so the system call confirmation is always shown.' \
  "$shipping" '"telprompt' || fail=1

scan "a live emergency number appears as a literal. These belong in SafetyContent, behind an explicit user confirmation." \
  "$shipping" '"[[:space:]]*((sms|tel):?(//)?)?[[:space:]]*(18000|999|112)[[:space:]]*"' || fail=1

# emergencysms.org.uk was taken over and now serves a gambling affiliate site;
# emergencysms.net is dead. Both are still linked from UK police and fire pages, so a
# well-meaning edit could reintroduce one. Match only a real URL, so the many places
# that legitimately warn about these domains do not trip the check.
scan "a known-hostile or dead emergency domain is linked. Use relayuk.bt.com." \
  "$all" '://[^"'"'"'[:space:]]*emergencysms\.(org\.uk|net)' || fail=1

[ "$fail" -eq 0 ] && echo "OK: safety code rules pass."
exit "$fail"
