#import "../metadata.typ": book-meta

// Every bynk-lang/bynk issue the chapters cite, and its state when this
// draft was made. scripts/check-book-issues.sh keeps the list in step with
// the chapters; check each state with `gh api repos/bynk-lang/bynk/issues/N`.

= Appendix: Issues cited <issues-cited>

Where Bynk doesn't yet do what a chapter needs, the chapter says so where it
matters, with the issue in `bynk-lang/bynk` that tracks it. Each is listed
here, one row to an issue, with its state at #book-meta.bynk-version on
8 December 2026. Most were found while writing this book, which is drafted
before Bynk 1.0 partly so that they can be fixed first.

#figure(
  block(width: 100%)[
    #set text(size: 8.7pt, hyphenate: false)
    #set par(justify: false, leading: 0.6em, first-line-indent: 0pt)
    #table(
      columns: (0.5fr, 2.6fr, 0.6fr, 0.5fr),
      inset: (x: 0.55em, y: 0.52em),
      stroke: (x, y) => if y == 0 { (bottom: 0.8pt + rgb("#4b44d6")) } else { none },
      table.header(
        text(weight: "semibold")[Issue],
        text(weight: "semibold")[What it tracks],
        text(weight: "semibold")[Chapters],
        text(weight: "semibold")[State],
      ),
      [5215], [Binding a literal and comparing it with a different one in an `expect` emits TypeScript that `tsc` refuses.], [1], [Open],
      [5217], [A failed `&&`, `||` or `implies` reports no values.], [1], [Open],
      [5213], [`bynk.contract.restated_by_test` never fires for a `property`, for a clause written with `is`, or for a call made inside the `expect`.], [3, 6], [Open],
      [5214], [The runner doesn't attack a contract on a function that takes a record, and the run doesn't say so.], [3, 6], [Open],
      [5223], [A bare `Val` of an opaque type ignores the type's refinement and its `@example`.], [4, 5], [Open],
      [5225], [A `property` whose `where` rejects every draw passes without running its body.], [5], [Open],
      [5226], [A property with several bindings is reported as shrunk well short of the smallest failing values.], [5], [Open],
      [5261], [`bynk.property.restates_refinement` knows only `Positive` and `NonNegative`, so it misses a property that restates an `InRange` or other bound.], [5], [Open],
      [5227], [A plain `Int` is almost never drawn between 1,000 and 10⁹, so a contract attack misses a limit inside that range.], [6], [Open],
      [5228], [A contract failure prints a `Result` or record `result` as `[object Object]`.], [6], [Open],
      [5253], [A `stub` of a capability reached through a consumed adapter is accepted, but never reaches the adapter; an adapter capability no case stubs crashes with a `TypeError`.], [7], [Open],
      [5254], [Observing a capability in an adapter's suite emits TypeScript that doesn't type-check.], [7], [Open],
      [5255], [A failed observation reports only its clause, not the calls that were recorded.], [8], [Open],
      [5205], [A case-scoped `D1` stub in a suite whose helpers name another context's type fails `tsc`.], [9], [Fixed on main],
      [5206], [A case hangs when it observes a capability after `within` times out on a stub one provider down.], [9], [Fixed on main],
      [5157], [`seed` takes only a raw JSON record, unchecked until the instance loads it; main adds a typed record of an earlier version, checked against the lock.], [10], [Fixed on main],
      [5262], [A history property draws each call's arguments on their own, so a call that names what an earlier call made, such as releasing a reserved order, is almost never generated.], [11], [Open],
      [5189], [A case can open a WebSocket only as a `Bearer` caller, at any tier, so an `Oidc` or cookie socket is tested by joining its agent directly. Fixed on main by pull request 5196.], [12], [Fixed on main],
      [5264], [Below `system`, the `expect` after a `Wire` or failure-principal call suggests consuming `CallOutcome`, the wrong type.], [12], [Open],
      [5268], [`--coverage` lists the standard library's own files and counts them in the total.], [13], [Open],
      [5269], [`--mutate` weakens `ensures` and `transition` clauses, which no passing case can kill, and `[test.mutate]` can't exclude a clause without its declaration's body.], [13], [Open],
      [5204], [`--smoke` writes a suite that does not check when a route takes a commons type, and none for some contexts.], [14], [Fixed on main],
      [5267], [A run `--against` a target follows a `303`, so a case can't see `SeeOther`.], [14], [Open],
      [5270], [A run `--against dev` emits the remote retry helper and the in-process one under the same name, so the shop's `system` suites fail `tsc`.], [14], [Open],
      [5271], [Against a target, an `Oidc` case fails at run time with a message about an in-process Worker, rather than being refused as unsupported.], [14], [Open],
      [5272], [`--smoke` passes `RequestHeaders` to a streamed upload route, which takes `UploadHeaders`.], [14], [Open],
      [5274], [A case can't claim by name that a function refused its `requires`: `violates` takes only an agent's rules.], [13], [Open],
      [5281], [`--coverage` doesn't count lines that run inside a `system` case's in-process Workers.], [13], [Open],
    )
  ],
  caption: [Issues cited, and their state when the draft was checked.],
)
