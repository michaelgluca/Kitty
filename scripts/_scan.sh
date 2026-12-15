# Shared helper. Sourced, not executed.
#
# scan <description> <file-list> <extended-regex>
#   Prints matches and returns 1 if any were found, 0 otherwise.
#   Also returns 1 if grep reported an error, so an unreadable file is never a pass.
#   Uses OUTPUT, not exit status: `git ls-files | xargs -r grep` exits 0 when the
#   input is empty because xargs never runs grep, which silently inverts the test.
scan() {
  local desc="$1" files="$2" pattern="$3" hits errors errfile
  [ -z "$files" ] && return 0
  # grep's exit status cannot tell "no match" from "could not read the file" once
  # xargs has folded both into 123, so the error stream is what is checked. It used
  # to be discarded, which turned a file grep could not open into a pass.
  errfile=$(mktemp)
  hits=$(printf '%s\n' "$files" | tr '\n' '\0' | xargs -0 grep -nE -- "$pattern" /dev/null 2>"$errfile" || true)
  errors=$(cat "$errfile"); rm -f "$errfile"
  if [ -n "$errors" ]; then
    echo "FAIL: $desc"
    echo "    the scan itself failed, so these files were not checked:"
    printf '%s\n' "$errors" | sed 's/^/    /'
    return 1
  fi
  if [ -n "$hits" ]; then
    echo "FAIL: $desc"
    printf '%s\n' "$hits" | sed 's/^/    /'
    return 1
  fi
  return 0
}
