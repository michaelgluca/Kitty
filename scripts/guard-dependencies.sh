#!/usr/bin/env bash
# ADR-0007: zero third-party dependencies. Fail the build if one appears.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0

# Xcode project package references
pbx_hits=$(git ls-files '*.pbxproj' | tr '\n' '\0' \
  | xargs -0 -r grep -nE 'XCRemoteSwiftPackageReference|remoteSwiftPackageReferences|repositoryURL' /dev/null || true)
if [ -n "$pbx_hits" ]; then
  echo "FAIL: a remote Swift package reference exists in the Xcode project."
  printf '%s\n' "$pbx_hits" | sed 's/^/    /'
  fail=1
fi

# Package.swift remote and binary dependencies (local path: deps are fine and
# expected). Each manifest is read with comments removed and all whitespace
# collapsed, so `.package(` with `url:` on the next line is still one match. The
# line-by-line check this replaces passed exactly that.
while IFS= read -r manifest; do
  [ -f "$manifest" ] || continue
  hits=$(python3 -c '
import re, sys
text = open(sys.argv[1], encoding="utf-8").read()
text = re.sub(r"/\*.*?\*/", " ", text, flags=re.S)
text = re.sub(r"//[^\n]*", " ", text)
flat = re.sub(r"\s+", "", text)
found = []
if re.search(r"\.package\((url|id):", flat):
    found.append("a remote .package(url:) or .package(id:) dependency")
if ".binaryTarget(" in flat:
    found.append("a .binaryTarget, which is precompiled code nobody can review")
if re.search(r"\.package\((?!path:)", flat):
    found.append("a .package( that is not a local path: dependency")
if re.search(r"unsafeFlags|\.plugin\(", flat):
    found.append("unsafeFlags or a build plugin")
print("\n".join(dict.fromkeys(found)))
' "$manifest")
  if [ -n "$hits" ]; then
    echo "FAIL: $manifest declares:"
    printf '%s\n' "$hits" | sed 's/^/    /'
    fail=1
  fi
done < <(git ls-files 'Package.swift' '*/Package.swift' '*Package@swift-*.swift')

# A resolved file means something was resolved from outside the repository.
if git ls-files | grep -Eq '(^|/)Package\.resolved$'; then
  echo "FAIL: Package.resolved is committed. Local path dependencies never produce one."
  git ls-files | grep -E '(^|/)Package\.resolved$' | sed 's/^/    /'
  fail=1
fi

# Other package managers have no place here
for f in Podfile Podfile.lock Cartfile Cartfile.resolved Mintfile; do
  if git ls-files | grep -Eq "(^|/)$f\$"; then
    echo "FAIL: $f is present. This project uses SwiftPM only, with no remote dependencies."
    fail=1
  fi
done

# Vendored source
if git ls-files | grep -Eq '(^|/)(Pods|Carthage|Vendor|ThirdParty)/'; then
  echo "FAIL: vendored third-party source tree found."
  fail=1
fi

# Precompiled code. A committed binary is a dependency with no manifest entry at all.
binaries=$(git ls-files | grep -E '(\.(xcframework|framework|bundle)/|\.(a|dylib|so|o|xcframework|artifactbundle)$)' || true)
if [ -n "$binaries" ]; then
  echo "FAIL: precompiled binaries are committed. Everything in this app is built from source in the repository."
  printf '%s\n' "$binaries" | sed 's/^/    /'
  fail=1
fi

[ "$fail" -eq 0 ] && echo "OK: no third-party dependencies (ADR-0007)."
exit "$fail"
