#!/usr/bin/env bash
# CONTRIBUTING.md: no user-facing string literals. Everything a person reads goes
# through the String Catalog, so it can be reviewed in one place and translated.
#
# Two things are checked in the app and in SafetyUI:
#
#   1. A string literal handed straight to a SwiftUI view or modifier that displays
#      text must carry `bundle: .module`. Without it SwiftUI looks in the app's main
#      bundle, finds nothing, and shows the literal itself: either raw English that
#      was never in the catalogue, or a bare key such as "alert.button.title".
#   2. Every key used that way, or through Strings.localized("..."), must exist in
#      the catalogue.
#
# Text(verbatim:) is the deliberate way to show a value that is not prose (a phone
# number, a step number) and is not matched.
set -euo pipefail
cd "$(dirname "$0")/.."

CATALOG="Packages/SafetyUI/Sources/SafetyUI/Resources/Localizable.xcstrings"
[ -f "$CATALOG" ] || { echo "OK: no String Catalog yet."; exit 0; }

sources=$(git ls-files 'Packages/SafetyUI/Sources/*.swift' 'App/*.swift' || true)
[ -n "$sources" ] || { echo "OK: no UI sources yet."; exit 0; }

status=0
printf '%s\n' "$sources" | tr '\n' '\0' | xargs -0 python3 -c '
import json, re, sys

catalog = sys.argv[1]
# An interpolated key such as "filter.resultCount \\(count)" is stored in the
# catalogue with a format specifier, "filter.resultCount %lld". Both are reduced to
# the same placeholder before they are compared.
specifier = re.compile(r"%(?:\d+\$)?(?:lld|ld|d|u|llu|lf|f|@|s)")
interpolation = re.compile(r"\\\((?:[^()]|\([^()]*\))*\)")
keys = {specifier.sub("%", key) for key in json.load(open(catalog, encoding="utf-8"))["strings"]}
def known(literal):
    return interpolation.sub("%", literal) in keys

views = (r"Text|Label|Button|Toggle|Section|Picker|Link|LabeledContent|ContentUnavailableView|"
         r"TextField|SecureField|Menu|DisclosureGroup|NavigationLink|Tab|ProgressView|Stepper|GroupBox|DatePicker|ShareLink")
modifiers = (r"navigationTitle|accessibilityLabel|accessibilityHint|accessibilityValue|alert|"
             r"confirmationDialog|help|badge|tabItem|navigationSubtitle")
displayed = re.compile(r"(?:\b(?:%s)|\.(?:%s))\(\s*\"((?:[^\"\\]|\\.)*)\"([^\n]*)" % (views, modifiers))
looked_up = re.compile(r"(?:Strings\.localized|\blocalized|String\(localized:|LocalizedStringKey|LocalizedStringResource|NSLocalizedString)\(\s*\"((?:[^\"\\]|\\.)*)\"")

problems = []
for path in sys.argv[2:]:
    try:
        lines = open(path, encoding="utf-8").read().split("\n")
    except OSError as error:
        problems.append(f"{path}: could not be read, so it was not checked: {error}")
        continue
    for number, line in enumerate(lines, 1):
        code = line.split("//", 1)[0] if line.lstrip().startswith("//") else line
        for match in displayed.finditer(code):
            literal, rest = match.group(1), match.group(2)
            if "bundle: .module" not in rest:
                problems.append(f"{path}:{number}: \"{literal}\" is shown without `bundle: .module`, so it never reaches the String Catalog")
            elif not known(literal):
                problems.append(f"{path}:{number}: \"{literal}\" is not a key in the String Catalog")
        for match in looked_up.finditer(code):
            if not known(match.group(1)):
                problems.append(f"{path}:{number}: \"{match.group(1)}\" is not a key in the String Catalog")

if problems:
    print("FAIL: user-facing text that does not come from the String Catalog.")
    for problem in dict.fromkeys(problems):
        print("    " + problem)
    sys.exit(1)
print("OK: user-facing text comes from the String Catalog.")
' "$CATALOG" || status=1
exit "$status"
