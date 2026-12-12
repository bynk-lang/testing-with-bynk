#!/usr/bin/env bash
#
# The appendix in backmatter/issues.typ lists every bynk-lang/bynk issue or
# pull request the chapters cite, in its first table. This fails if a chapter
# cites one that table doesn't list, or it lists one no chapter cites, so the
# two can't drift apart as chapters are revised. The second table, after the
# `// found-while-drafting` mark, lists fixed issues the chapters no longer
# cite; this fails if a chapter cites one of those. It doesn't check an issue's
# state; that is a dated snapshot, refreshed by hand when the pin moves.

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cited="$(grep -o -h '#[0-9]\{4\}' "$ROOT"/chapters/*.typ | tr -d '#' | sort -u)"
rows() { grep -o '^[[:space:]]*\[[0-9]\{4\}\],' | tr -dc '0-9\n' | sort -u; }
listed="$(sed '/^\/\/ found-while-drafting$/,$d' "$ROOT/backmatter/issues.typ" | rows)"
fixed="$(sed -n '/^\/\/ found-while-drafting$/,$p' "$ROOT/backmatter/issues.typ" | rows)"

missing="$(comm -23 <(printf '%s\n' "$cited") <(printf '%s\n' "$listed"))"
extra="$(comm -13 <(printf '%s\n' "$cited") <(printf '%s\n' "$listed"))"

fail=0
for n in $missing; do
  echo "FAIL  #$n is cited in a chapter but missing from backmatter/issues.typ"
  fail=1
done
for n in $(comm -12 <(printf '%s\n' "$cited") <(printf '%s\n' "$fixed")); do
  echo "FAIL  #$n is cited in a chapter but listed as fixed in backmatter/issues.typ"
  fail=1
done
for n in $extra; do
  echo "FAIL  #$n is listed in backmatter/issues.typ but no chapter cites it"
  fail=1
done
if [ "$fail" -eq 0 ]; then
  echo "Every cited issue ($(printf '%s\n' "$cited" | grep -c .)) is listed in the appendix."
fi
exit "$fail"
