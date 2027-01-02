# Source map

Where each chapter's code lives, and the convention to follow.

## Convention

- **The system under test is the finished shop, once.** `snippets/shop/` is
  `bynk-lang/shop` at the commit in `snippets/SHOP-COMMIT`, and every chapter
  that needs only the shop as it is quotes that one copy. Its run, where a
  chapter quotes it, is a transcript under the chapter's directory
  (`snippets/chapter-NN/test-run.txt`, project `shop`).
- **Variants.** A chapter that needs a refusal, a changed file or an extra
  suite adds a project beside its text (`snippets/chapter-NN/<name>/`): the
  subset of the shop it needs, plus its own files, listed in
  `snippets/SHOP-VARIANTS.tsv`. Keep a variant as small as `bynk check` and
  `bynk test` allow (the contexts it consumes, and `shop.values`).
- **Moving the shop.** Copy the shop's files into `snippets/shop/`, move
  `SHOP-COMMIT`, copy any changed file into the variants that share it, and
  re-run the gates. `scripts/check-book-shop.sh` fails until the copies agree
  with the shop and with each other.
- **Quote by text, not by line.** A chapter quotes part of a shop file with
  `source-between(read(path), first, last: "}", nth: 1)` from `template.typ`:
  from the line that begins with `first` (a case's or function's opening line)
  through the next top-level `}`. A change elsewhere in the file can't move the
  excerpt, and a renamed or deleted case stops the build instead of quoting
  the wrong lines. An excerpt of several blocks ends with `after:`, the
  opening line of its last block, rather than with `nth:`, which counts blocks
  and so can still shift.
- **Snippet copies go in their own pull request.** The review bot skips a pull
  request over 5,000 lines, so a chapter's new variants and a shop move land
  before the chapter that quotes them.
- **The returns desk** lives once, at `snippets/returns-desk/`, and chapter 12
  reads it directly.
- **Quoted runs** come from `bynk test .` and are listed in
  `snippets/TRANSCRIPTS.tsv` with kind `test`; `scripts/check-book-tests.sh`
  diffs them on every build.

| Ch | Snippet projects | Book pages to link |
| -- | -- | -- |
| 1 | `shop`; `chapter-01/broken` (inventory, with two claims made wrong; transcript `chapter-01/failures.txt`, kind `test-fail`), `assert-helper` (refusal), `conventional.test.ts` (not gated) | reference/testing; concepts/testing/philosophy |
| 2 | `shop`; `chapter-02/broken` (inventory, three claims about failure set up to fail; transcript `chapter-02/failures.txt`, kind `test-fail`), `bound-fault` (refusal), `conventional.test.ts` (not gated) | reference/testing (`expect`, `is` bindings, `?` in a case, `faults`, `violates`, stubbing an agent operation) |
| 3 | `shop`; `chapter-03/restates` (payments and its dependencies, plus a property restating `fakeCharge`'s contract; checks clean at 0.915.0 because of bynk-lang/bynk#5213, so when that is fixed it becomes a `fail` or `warn` row, whichever the diagnostic's severity is then), `conventional.test.ts` (not gated); transcript `chapter-03/test-run.txt` | concepts/testing/philosophy; reference/testing (contracts, transitions, history properties); reference/agent-invariants; diagnostics/bynk.contract.restated_by_test |
| 4 | `shop`; `chapter-04/fabricated` (checks the chapter's table of what `Val` gives), `needs-pin` (`SkuCode` without its `@example`), `stale-example` (the pattern grows a digit, the examples don't), `opaque` (`test-fail`: `Val[Sku]` is `"mock"`, bynk-lang/bynk#5223; when that is fixed the run passes and the transcript row must change), `plain-string` (`Val[String]` is refused), `pin-opaque` (a pin on an opaque type), `pin-zero` (a pin outside the refinement), `conventional.test.ts` (not gated); transcript `chapter-04/opaque-run.txt` | reference/testing (`Val[T]`, `@example`); diagnostics/bynk.val.needs_pin, bynk.types.example_violates, bynk.val.unsupported_kind, bynk.val.pin_unsupported, bynk.val.literal_violates |
| 5 | `shop`; `chapter-05/broken` (`test-fail`, run with the seed in its `SEED` file: two wrong claims about `total`, one over a record and one over its fields, and a property behind a filter nothing passes, which passes because of bynk-lang/bynk#5225), `restates-range` (must stay clean: a refinement restated over a range isn't flagged; when the lint learns ranges this becomes a `warn` row), `conventional.test.ts` (fast-check, not gated); transcript `chapter-05/failures.txt` | reference/testing (`property` / `for all`); book/guides/testing/run-tests (seeds and shrinking) |
| 6 | `shop`; `chapter-06/off-by-one` (`test-fail`: `fakeCharge` declines at the limit; the attack passes, bynk-lang/bynk#5227, and a case at the limit fails on the guard), `chapter-06/wrong-limit` (`test-fail`: a limit of 100, which the attack finds), each run with its `SEED`, `conventional.test.ts` (not gated); transcripts `chapter-06/off-by-one.txt`, `chapter-06/wrong-limit.txt` | reference/testing (contracts) |
| 7 | `shop` (`tests/shop/gateway.bynk` from shop PR 66); `chapter-07/stub-body`, `rhs-type`, `stub-late`, `agent-returns`, `unstubbed-service` (refusals), `unstubbed` (`test-fail`: one case with nothing stubbed, and one stubbing `Fetch` from the payments suite, which never reaches the binding; bynk-lang/bynk#5253), `conventional.test.ts` (not gated); transcript `chapter-07/unstubbed.txt` | reference/testing (`stub`, stubbing a consumed service, stubbing an agent operation, `returns each`); diagnostics/bynk.stub.*, bynk.tier.cross_context_needs_system |
| 8 | `shop`; `chapter-08/broken` (`test-fail`: the order handler charges the unit price and keeps the stock on a decline; diff `broken.diff`), `traced` (`test-fail`: the same, with `trace` printing the calls), `moved-log` (`test-fail`: the unavailable log moved into `authorise`; diff `moved-log.diff`), `not-consumed` (refusal: observing the adapter's `Fetch`), `conventional.test.ts` (not gated); transcripts `broken.txt`, `traced.txt`, `moved-log.txt` | reference/testing (observation, `trace`) |
| 9 | `shop` (inventory cases on `advance Clock`, from shop PR 66; the payments `within` cases); `returns-desk` (the `R2` photo case); `chapter-09/advance-int`, `after-int` (refusals), `conventional.test.ts` (not gated) | reference/testing (time in tests, latency and virtual time, platform capabilities under test); reference/bynk-capabilities (D1 testing) |
| 10 | `shop` (the payments `fixture`, the ledger's `seed … raw` cases and `migrate from 1`, `ledger_system.bynk`'s `D1.peek` and `D1.seed`, the orders snapshot); `chapter-10/view-total` (`test-fail`: `OrderView` gains a `total`; diff `view-total.diff`), `view-total-accepted` (`test`: the snapshot `--update-snapshots` writes; diff `view-total-snapshot.diff`), `refused` (four refusals in one project), `conventional.test.ts` (not gated); transcripts `view-total.txt`, `view-total-accepted.txt` | reference/testing (snapshots, `fixture`, reading and seeding a participant's database, seeding an agent's stored record); reference/fixtures |
| 11 | `shop` (Order's transitions and the `History[Inventory]` properties, from shop PR 68); `chapter-11/restates` (refusal: a `History[Order]` property restating `cancelled_is_final`), `restates-shapes` (refusal: the last two transitions restated as they are written, refused since 1.6.0, bynk-lang/bynk#5745), `restates-reworded` (must stay clean: `cancelled_only_once_placed` restated with its alternatives swapped, which the check doesn't see; if it ever does, this becomes a `fail` row and chapter 11 changes), `stale-twice` (`test-fail`, SEED: `releaseStale` keeps its holds; diff `stale-twice.diff`), `keeps-hold` (`test-fail`, SEED: `commit` keeps its hold, which only a case catches: the cross-step property counts what came in, not what was sold, and generated ids rarely line up, bynk-lang/bynk#5262; diff `keeps-hold.diff`), `conventional.test.ts` (fast-check model-based, not gated); transcripts `stale-twice.txt`, `keeps-hold.txt` | reference/testing (history properties, step invariants); reference/agent-invariants |
| 12 | `shop` (`inventory_system.bynk`, `by Stale` and the Bearer refusals, from shop PR 69); `returns-desk` (its `shop.values` copied from shop f1cf353, not checked by `check-book-shop.sh`); `chapter-12/refused` (`Wire`, `by Forged` below `system`, `by Expired` on a `Signature` route; bynk-lang/bynk#5264), `conventional.test.ts` (not gated) | reference/testing (`Wire`, `HttpOutcome`, failure principals, cron and queue at `system`, WebSocket at `system`); reference/http (forms, multipart, streamed bodies, cookies); reference/actors |
| 13 | `shop` (the cases coverage asked for, and `bynk.toml`'s note on the survivors, from shop PR 70); `chapter-13/uncovered` (the orders tests before those cases, run with `--coverage`; its transcript quotes only the orders row); `run` transcripts on `shop`: `coverage.txt` (`--coverage`) and `fake-charge.txt` (`--mutate --only shop.payments.fakeCharge`) | reference/testing (coverage, mutation); reference/tooling/manifest (`[test.mutate]`); reference/tooling/bynk-cli (mutation testing) |
| 14 | `shop` (`values.bynk`'s doc examples; `orders_system.bynk` keyed by `run.id`, from shop PR 70); `chapter-14/stale-doc` (`test-fail`: the sku pattern changes and a doc example fails; diff `stale-doc.diff`); `run` transcript `doc-examples.json` (`--format json --suite shop.values`) | reference/testing (doc examples, `run.id`); book/guides/testing/against-a-running-system; reference/tooling/bynk-cli (`--smoke`, `--against`, `--inspect`, `--format`) |
