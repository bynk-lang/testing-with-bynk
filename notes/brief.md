# Editorial brief

## Working proposition

The online Bynk Book documents the language, *Architecture that compiles*
argues for its design, and *Building with Bynk* teaches it by building a shop.
Each of those spends one chapter on testing, and they do different jobs with
it: *Architecture that compiles* (ch. 9) argues that tests should preserve the
architecture, and the guide (ch. 11) teaches three tiers and stubs on one
system. Neither teaches the middle of the subject: deciding which rung a claim
belongs on, generated values and properties, contracts the runner attacks,
test data, the long tail of entry points and failure principals, and judging a
suite with coverage and mutation.

This book is that middle: a short practitioner's book on *verifying* a Bynk
system, organised by the predicate ladder, with the finished shop as the system
under test.

Bynk's own documentation frames testing as one predicate surface over a
widening subject: value, domain, call, snapshot, step, interaction, history.
That ladder is the book's spine.

## Reader

A developer who has finished *Building with Bynk*, or has built a Bynk service
of their own, and knows a conventional test stack: vitest or Jest, a mocking
library, fast-check or Hypothesis, Miniflare. They do not need persuading that
testing at declared seams is right; they need to know where each claim goes.

## Promise

By the end the reader can put any claim about a Bynk system on the right rung,
write the suite for it at the right tier, feed it honest data, and measure
whether the suite would notice a bug.

## This book is

- organised by the predicate ladder, one rung per part, with the shop as the
  system under test;
- candid about what a run proves and what it doesn't (a history property
  samples; it never proves liveness);
- held by the same snippet gates as the other two books, with
  `scripts/check-book-tests.sh` doing most of the work.

## This book is not

- the testing reference (the online Book keeps that);
- the argument for testing at declared seams (that is *Architecture that
  compiles*, ch. 9);
- a second tour of the shop's build (that is the guide).

## Size

Fourteen chapters of about 2,000 words, roughly 28,000 words: no longer than
either existing book. Folding chapter 9 into 7 and 8, and 14 into 13, would
bring it to twelve if a shorter book is wanted.

## The system under test

- **The finished shop.** Use `bynk-lang/shop` at its finished state; don't
  rebuild it. Additions to its source go into the shop first, so the guide and
  this book read the same code. Name the guide chapter each feature came from.
- **Shop additions this book relies on**, made in the shop's 0.915.0 round:
  `ensures` on `total` and `fakeCharge`, a gateway call bounded with `within`,
  a `migrate` step, a formatted `Sku` with an `@example`, a D1 read model in
  the ledger, smoke and mutation set-up, doc examples, and the stronger tests
  (history, snapshots, fixture). Each has a knock-on for the guide; see the
  plan doc.
- **No pricing rule.** Properties over `total` and the refinements carry
  chapter 5.
- **The returns desk.** Browser-facing entry points (forms, multipart, signed
  cookies, `Oidc`, WebSockets, assets) live in a companion project,
  `snippets/returns-desk/` (context `shop.returns`), in this repository. It is
  built after 0.915.0 is published and the shop is updated. It folds into the
  shop as a storefront in 1.x.
- **Guide ch. 11 stays as it is.** It is sufficient for its own reader; it
  gains only a pointer to this book.

## Keeping it true before 1.0

Draft now against 0.915.0 rather than wait for 1.0: drafting tests the testing
surface itself, and anything it exposes can be fixed before the stability
promise sets. The testing surface should be inside the 1.0 promise, so churn
is a reason to draft now, not to wait.

- Every listing is a snippet project under `snippets/`, held by the gates in
  the README.
- The book pins one Bynk release (`BYNK_VERSION` and `metadata.typ`'s
  `bynk-version`) and prints it. Until 0.915.0 is published the pin is
  0.909.1, the latest release; the canary's bump pull request moves it.
- The org canary re-runs the gates against every new release and opens a
  `canary` issue when a chapter stops being true. Expect Parts III to V to be
  flagged most: testing is one of the most active areas of the compiler.
- **Finding issues is the point.** Each chapter ends its drafting pass with
  any rough edge filed against `bynk-lang/bynk`, so fixes land before 1.0.
  Chapters 5 (shrinking) and 13 (`--mutate`) are the likeliest to find some.
- **Moving the pin.** As in the guide: install the release beside the current
  one, run every gate, regenerate what the chapters quote, then sweep the
  prose for the old version and for cited issues
  (`grep -rn "<old version>\|#[0-9]\{4\}" chapters/`).
- **Flaky paths.** Avoid the workerd system-test paths still listed as flaky
  (Postgres/Hyperdrive, AI streaming, cron failure) until that is fixed.

## Teaching around open bugs

As in the guide: teach the working form and say why, with the issue number,
rather than what the compiler accepts but the runtime breaks. Known now: a
`system` case's WebSocket `open` accepts only Bearer callers
(bynk-lang/bynk#5189), which chapter 12's staff live view meets.

## Overlap to avoid

- Don't retell *Architecture that compiles* ch. 9's argument (seams, realism
  as a setting, driving histories). Cite it in one line and move to practice.
- Don't repeat the guide's tier walk-through. Chapter 12 starts where guide
  ch. 11 stops, with what else `system` can drive.
- Don't reuse that book's pricing example or the reference's `Wallet`
  examples. The guide's `History[Order]` property can be cited from the shop's
  tests; the history chapter centres on a new one, `History[Inventory]`.
- Don't become the reference. Link the online Book for full syntax.

## Working principles

1. Begin with what the reader would write in TypeScript; introduce the Bynk
   construct as the alternative.
2. One system under test, the shop, plus the returns desk for chapter 12.
3. Show a compiler refusal where it teaches the rule.
4. End each chapter with what the construct costs, and say what a green run
   doesn't prove.
5. Leave exact syntax to the online Book, and link to it.
6. Compile-test, format-check, type-check and run every listing; quote runs
   only through `snippets/TRANSCRIPTS.tsv`.
7. Sentence case for book, part, chapter and section titles.
8. Address the reader as "you"; British spelling. Otherwise follow the guide's
   house style: a `#lead-in` before every listing, listings read from
   `snippets/`, refusals quoted with `#compiler-message`.

## Working title

**Testing with Bynk**: *Confidence that follows the architecture.* Both are
provisional.

## Source

The plan this brief is drawn from: "A testing book for Bynk: recommendation
and outline" (Claude Doc, 8 December 2026).
