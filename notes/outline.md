# Outline

Five parts that climb the ladder from one value to a whole run, then step back
to judge the suite. Each chapter opens with what the reader would write in
TypeScript, as the guide does, and ends with what the construct costs.

"Shop" says what the shop needs for the chapter: *tests only*, or the source
addition it relies on (made in the shop first; see `brief.md`).

## Preface

Who this is for, the release it pins, and how to read it beside the guide.

## Part I: One predicate

### 1. A claim is a predicate

`suite`, `case`, `expect`; why there is no matcher library; `expect` outside a
case as a compile error.
Replaces: `describe`/`it` and `expect(…).toBe`.
Shop: tests only.

### 2. Claims about failure

`is` bindings, `?` in a case, `expect … faults`, `expect … violates`, reading
a failure report.
Replaces: `toThrow` and hand-rolled error matching.
Shop: tests only (`violates available_non_negative` on `Inventory`).

### 3. Choosing the rung

The ladder as a decision: case, contract, property, invariant, transition,
history. `bynk.contract.restated_by_test` as the rule that a test should not
repeat a contract. This chapter is the book's map.
Shop: tests only.
**Draft first**: it fixes the spine and shows whether the ladder carries a
whole book.

## Part II: Values and domains

### 4. Values you don't care about

`Val[T]`, pins, `@example`, `bynk.val.needs_pin`.
Replaces: factories and builders.
Shop: a formatted `Sku` (a `Matches` pattern such as `ABC-1234`) with an
`@example`.

### 5. Claims over a domain

`property` and `for all`, boundary values from refinements, shrinking and
reproducing a counterexample.
Replaces: fast-check.
Shop: properties over `total` and the refinements (Ok exactly when the product
fits). No pricing rule.

### 6. Contracts the runner attacks

`requires` and `ensures`, the dev-build guard stripped from production, and
when a contract beats a test.
Shop: `ensures` on `total` and on `fakeCharge` (declines exactly over the
limit); `requires` where a precondition is real.

## Part III: Seams and collaborators

### 7. Stubs at the declared seam

`stub` call patterns, `fails`, `returns each`, stubbing a consumed service and
an agent operation, why a stub has no body.
Replaces: `vi.mock` and hand-written fakes.
Shop: tests only.

### 8. Observation without spies

`called once with`, `never called`, order, `trace(Cap.op)`; which
interactions belong in a scenario and which make refactoring expensive.
Shop: tests only.

### 9. Time, latency and the platform

Virtual time, `advance Clock`, stub latency with `after` and `never`, `within`
and `race` under test, platform doubles (D1, Postgres, R2, Workers AI).
Shop: the gateway call bounded with `within`, failing as `Unavailable`.
Avoid the still-flaky workerd system-test paths.

## Part IV: State and the whole system

### 10. Test data

`seed` an agent's stored record, seed and peek a participant's database,
`fixture`, snapshots, and seeding older schema versions to test a migration.
Shop: the D1 read model in the ledger (agreed 8 December); a `migrate` step
when `Hold` gains a field; snapshots of `OrderView` and `Totals`; a sample
processor webhook as a `fixture`.

### 11. Steps and histories

`invariant` and `transition` as tests you never write, `History[Agent]`, why
histories are driven and never fabricated, and the honest limit of a sample.
Shop: the guide's `History[Order]` property moved into `shop/tests`; a new
`History[Inventory]` property (stock is conserved across reserve, commit and
release), which this chapter centres on.

### 12. Every way in

Driving HTTP, forms, multipart, streams, cookies, events, cron, queues and
WebSockets at `system`; the eleven failure principals as an auth checklist;
`Wire` rejections and `HttpOutcome`. Starts where guide ch. 11 stops.
Shop: HTTP, cron, queue, events, signed webhook and Bearer actors from the
shop; everything browser-facing from the returns desk
(`snippets/returns-desk/`). Meets bynk-lang/bynk#5189 at the staff live view:
at 0.915.0 no case can open it as the `Oidc` staff actor, and the fix is due in
the next release.

## Part V: Trusting the suite

### 13. Would the tests notice?

`--coverage`, `--mutate` and `[test.mutate]`, reading surviving mutants.
Shop: `[test.mutate]` in `bynk.toml`; coverage and mutation in the shop's CI.

### 14. Tests in the pipeline

Doc examples, `--smoke`, `--against` a deployment and `run.id`,
`--format json` in CI, `--inspect`, and the VS Code Testing view.
Shop: a `--smoke` suite run `--against` a deploy; doc examples in
`shop.values`' `---` docs.

## Epilogue

What a green run proves, and what still needs a person.

## Appendices

- A. The diagnostics the book quotes.
- B. A rung-by-rung cheat sheet (claim, construct, tier).
- C. Open issues cited.

## Sequence

1. Bynk 0.915.0 is published.
2. The shop moves to 0.915.0 and takes the additions above in one round.
3. *Building with Bynk* moves to 0.915.0 with the knock-ons; ch. 11 gains a
   pointer here and otherwise stays as it is.
4. In parallel, this book drafts chapter 3 first, then the rest.
5. The returns desk is built ahead of chapter 12, against 0.915.0.
