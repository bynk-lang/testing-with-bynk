#!/usr/bin/env bash
#
# Keeps the book's copies of the shop honest.
#
# snippets/shop/ is the system under test: bynk-lang/shop at the commit in
# snippets/SHOP-COMMIT, with the files `bynk` reads (bynk.toml, the schema
# lock, src/, tests/, fixtures/, migrations/, snapshots/). This checks it
# against that commit, so the book can't quietly drift from the shop.
#
# A chapter that needs a refusal or a changed file makes a variant: a subset
# of snippets/shop/ plus its own files, listed in snippets/SHOP-VARIANTS.tsv.
# Every other file in a variant must match snippets/shop/ byte for byte, so a
# shop change can't reach one copy and miss another.
#
# Set SHOP_REPO to a local clone of bynk-lang/shop to skip the fetch.

set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SNIPPETS="$ROOT/snippets"
SHOP="$SNIPPETS/shop"
COMMIT="$(tr -d '[:space:]' < "$SNIPPETS/SHOP-COMMIT")"
PATHS=(bynk.toml bynk.schema.lock fixtures migrations snapshots src tests)
# What building in place leaves behind, ignored by .gitignore and here.
BUILT=(out out-js .bynk .wrangler node_modules)

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
fail=0

# 1. snippets/shop/ against bynk-lang/shop at SHOP-COMMIT.
repo="${SHOP_REPO:-}"
if [ -z "$repo" ]; then
  repo="$work/repo"
  if ! git init -q "$repo" ||
    ! git -C "$repo" fetch -q --depth 1 https://github.com/bynk-lang/shop.git "$COMMIT"; then
    echo "FAIL  could not fetch bynk-lang/shop at $COMMIT"
    exit 1
  fi
fi
if ! git -C "$repo" cat-file -e "$COMMIT^{commit}" 2>/dev/null; then
  echo "FAIL  $repo has no commit $COMMIT"
  exit 1
fi
mkdir -p "$work/upstream"
present=()
for p in "${PATHS[@]}"; do
  git -C "$repo" cat-file -e "$COMMIT:$p" 2>/dev/null && present+=("$p")
done
if ! git -C "$repo" archive "$COMMIT" "${present[@]}" | tar -x -C "$work/upstream"; then
  echo "FAIL  could not read bynk-lang/shop at $COMMIT from $repo"
  exit 1
fi
excludes=()
for b in "${BUILT[@]}"; do excludes+=(-x "$b"); done
if d="$(diff -r "${excludes[@]}" "$work/upstream" "$SHOP")"; then
  echo "  ok    shop                                       bynk-lang/shop@${COMMIT:0:7}"
else
  echo "FAIL    shop                                       differs from bynk-lang/shop@${COMMIT:0:7}"
  printf '%s\n' "$d" | sed 's/^/          | /'
  fail=1
fi

# 2. Each variant against snippets/shop/.
while IFS=$'\t' read -r project own; do
  case "$project" in '' | \#*) continue ;; esac
  dir="$SNIPPETS/$project"
  problem=""
  if [ ! -d "$dir" ]; then
    problem="listed in SHOP-VARIANTS.tsv but missing"$'\n'
  else
    IFS=',' read -r -a owned <<< "$own"
    for f in "${owned[@]}"; do
      [ -f "$dir/$f" ] || problem="$problem$f: listed as its own file but missing"$'\n'
    done
    while IFS= read -r f; do
      rel="${f#"$dir"/}"
      case "$rel" in out/* | out-js/* | .bynk/* | .wrangler/* | node_modules/*) continue ;; esac
      # A variant's lock is written by building it, and covers only its own
      # agents; one the repository doesn't track is build output.
      if [ "$rel" = bynk.schema.lock ] &&
        ! git -C "$ROOT" ls-files --error-unmatch "snippets/$project/$rel" >/dev/null 2>&1; then
        continue
      fi
      mine=0
      for o in "${owned[@]}"; do [ "$o" = "$rel" ] && mine=1; done
      [ "$mine" -eq 1 ] && continue
      if [ ! -f "$SHOP/$rel" ]; then
        problem="$problem$rel: not in snippets/shop/ and not listed as its own"$'\n'
      elif ! cmp -s "$f" "$SHOP/$rel"; then
        problem="$problem$rel: differs from snippets/shop/ and is not listed as its own"$'\n'
      fi
    done < <(find "$dir" -type f | sort)
  fi
  if [ -n "$problem" ]; then
    printf 'FAIL    %-42s\n' "$project"
    printf '%s' "$problem" | sed 's/^/          | /'
    fail=1
  else
    printf '  ok    %-42s %s\n' "$project" "matches snippets/shop/ apart from ${own//,/, }"
  fi
done < "$SNIPPETS/SHOP-VARIANTS.tsv"

# 3. A copy of the shop that nobody listed is a copy nobody checks.
listed="$(awk -F'\t' '$0 !~ /^[[:space:]]*(#|$)/ { print $1 }' "$SNIPPETS/SHOP-VARIANTS.tsv")"
while IFS= read -r toml; do
  rel="$(dirname "${toml#"$SNIPPETS"/}")"
  [ "$rel" = shop ] && continue
  grep -qE '^[[:space:]]*name[[:space:]]*=[[:space:]]*"shop"' "$toml" || continue
  if ! printf '%s\n' "$listed" | grep -qxF "$rel"; then
    printf 'FAIL    %-42s %s\n' "$rel" "a copy of the shop with no row in SHOP-VARIANTS.tsv"
    fail=1
  fi
done < <(find "$SNIPPETS" -name bynk.toml | sort)

echo
if [ "$fail" -eq 0 ]; then
  echo "The shop and its variants match bynk-lang/shop@${COMMIT:0:7}."
else
  echo "Copy the change into snippets/shop/ (and move SHOP-COMMIT), or list the"
  echo "file as a variant's own in snippets/SHOP-VARIANTS.tsv."
fi
exit "$fail"
