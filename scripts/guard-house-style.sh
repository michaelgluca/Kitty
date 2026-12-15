#!/usr/bin/env bash
# House style: no em-dashes anywhere in the repository. That covers what a person
# reads in the app (the String Catalog and the content pack), the docs, and the code
# and its comments, so nothing new slips in by copy and paste.
#
# Use a comma, a colon, brackets or a new sentence instead.
set -euo pipefail
cd "$(dirname "$0")/.."
# shellcheck source=scripts/_scan.sh
. scripts/_scan.sh

files=$(git ls-files | grep -v -E '\.(png|jpg|jpeg|pdf|storekit)$' || true)
if ! scan "em-dash found (use a comma, colon, brackets or a new sentence)" "$files" "$(printf '\342\200\224')"; then
  exit 1
fi
echo "OK: no em-dashes."
