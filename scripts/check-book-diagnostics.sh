#!/usr/bin/env bash
#
# The appendix in backmatter/diagnostics.typ lists every diagnostic code the
# chapters name. This fails if a chapter names one the appendix doesn't list,
# or the appendix lists one no chapter names, or a row's Chapters column
# isn't the chapters that name its code, so the two can't drift apart as
# chapters are revised. A code is `bynk.<group>.<name>`; file names such as
# bynk.schema.lock are not codes.

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

codes() {
  grep -o -h -E 'bynk\.[a-z_]+\.[a-z_]+' "$@" | grep -v -E '\.(lock|toml|bynk)$' | sort -u
}

named="$(codes "$ROOT"/chapters/*.typ)"
listed="$(grep -o -E '^[[:space:]]*\[`bynk\.[a-z_]+\.[a-z_]+`\],' "$ROOT/backmatter/diagnostics.typ" |
  grep -o -E 'bynk\.[a-z_]+\.[a-z_]+' | sort -u)"

fail=0
for c in $(comm -23 <(printf '%s\n' "$named") <(printf '%s\n' "$listed")); do
  echo "FAIL  $c is named in a chapter but missing from backmatter/diagnostics.typ"
  fail=1
done
for c in $(comm -13 <(printf '%s\n' "$named") <(printf '%s\n' "$listed")); do
  echo "FAIL  $c is listed in backmatter/diagnostics.typ but no chapter names it"
  fail=1
done
# The Chapters column: the numbers of the chapter files that name the code.
for c in $(comm -12 <(printf '%s\n' "$named") <(printf '%s\n' "$listed")); do
  want="$(grep -l -F "$c" "$ROOT"/chapters/[0-9]*.typ | sed -E 's#.*/0*([0-9]+)-.*#\1#' |
    sort -n | paste -sd, - | sed 's/,/, /g')"
  have="$(grep -F "[\`$c\`]," "$ROOT/backmatter/diagnostics.typ" |
    sed -E 's/.*\], \[([0-9, ]+)\],[[:space:]]*$/\1/')"
  if [ "$want" != "$have" ]; then
    echo "FAIL  $c: the appendix says chapters $have, but chapters $want name it"
    fail=1
  fi
done
if [ "$fail" -eq 0 ]; then
  echo "Every diagnostic named ($(printf '%s\n' "$named" | grep -c .)) is listed in the appendix."
fi
exit "$fail"
