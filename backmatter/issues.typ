#import "../metadata.typ": book-meta

// The first table lists every bynk-lang/bynk issue the chapters cite: the
// ones still open at the pinned release. The second, after the
// `found-while-drafting` mark, lists issues writing the book found that are
// now fixed; the chapters describe the fixed behaviour and cite none of them.
// scripts/check-book-issues.sh keeps both in step with the chapters; check
// each state with `gh api repos/bynk-lang/bynk/issues/N`.

= Appendix: Issues <issues-cited>

Where Bynk doesn't yet do what a chapter describes, the chapter says so where
it matters, with the issue in `bynk-lang/bynk` that tracks it. These are open
at #book-meta.bynk-version, checked on 30 December 2026:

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
      [5745], [`bynk.history.restates_invariant` misses a property that restates a transition written with an alternative or a payload pattern.], [11], [Open],
      [5746], [`--mutate` makes mutants that can never be built, and reports them as invalid.], [13], [Open],
    )
  ],
  caption: [Issues the chapters cite, open at the pinned release.],
)

The book was drafted before Bynk 1.0 partly to find places where Bynk didn't
yet do what a chapter needs, and writing it found many. The ones below
were each fixed by Bynk #book-meta.bynk-version, so the chapters describe what
Bynk now does and cite none of them. They are listed here as a record, with the
chapter each would have changed:

// Longer than a page, so it has to break.
#show figure: set block(breakable: true)

// found-while-drafting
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
        text(weight: "semibold")[Fixed in],
      ),
      [5215], [Binding a literal and comparing it with a different one in an `expect` emits TypeScript that `tsc` refuses.], [1], [0.923.1],
      [5217], [A failed `&&`, `||` or `implies` reports no values.], [1], [0.923.1],
      [5213], [`bynk.contract.restated_by_test` never fires for a `property`, for a clause written with `is`, or for a call made inside the `expect`.], [3, 6], [0.923.1],
      [5214], [The runner doesn't attack a contract on a function that takes a record, and the run doesn't say so.], [3, 6], [0.923.1],
      [5223], [A bare `Val` of an opaque type ignores the type's refinement and its `@example`.], [4, 5], [0.923.1],
      [5225], [A `property` whose `where` rejects every draw passes without running its body.], [5], [0.923.1],
      [5226], [A property with several bindings is reported as shrunk well short of the smallest failing values.], [5], [0.923.1],
      [5261], [`bynk.property.restates_refinement` knows only `Positive` and `NonNegative`, so it misses a property that restates an `InRange` or other bound.], [5], [0.923.1],
      [5227], [A plain `Int` is almost never drawn between 1,000 and 10⁹, so a contract attack misses a limit inside that range.], [6], [0.923.1],
      [5228], [A contract failure prints a `Result` or record `result` as `[object Object]`.], [6], [0.923.1],
      [5253], [A `stub` of a capability reached through a consumed adapter is accepted, but never reaches the adapter; an adapter capability no case stubs crashes with a `TypeError`.], [7], [0.923.1],
      [5254], [Observing a capability in an adapter's suite emits TypeScript that doesn't type-check.], [7], [0.923.1],
      [5255], [A failed observation reports only its clause, not the calls that were recorded.], [8], [0.923.1],
      [5205], [A case-scoped `D1` stub in a suite whose helpers name another context's type fails `tsc`.], [9], [0.923.1],
      [5206], [A case hangs when it observes a capability after `within` times out on a stub one provider down.], [9], [0.923.1],
      [5157], [`seed` takes only a raw JSON record, unchecked until the instance loads it; 0.923.1 adds a typed record of an earlier version, checked against the lock.], [10], [0.923.1],
      [5262], [A history property draws each call's arguments on their own, so a call that names what an earlier call made, such as releasing a reserved order, is almost never generated.], [11], [0.923.1],
      [5189], [A case can open a WebSocket only as a `Bearer` caller, at any tier, so an `Oidc` or cookie socket is tested by joining its agent directly.], [12], [0.923.1],
      [5264], [Below `system`, the `expect` after a `Wire` or failure-principal call suggests consuming `CallOutcome`, the wrong type.], [12], [0.940.0],
      [5268], [`--coverage` lists the standard library's own files and counts them in the total.], [13], [0.940.0],
      [5269], [`--mutate` weakens `ensures` and `transition` clauses, which no passing case can kill, and `[test.mutate]` can't exclude a clause without its declaration's body.], [13], [0.940.0],
      [5204], [`--smoke` writes a suite that does not check when a route takes a commons type, and none for some contexts.], [14], [0.923.1],
      [5267], [A run `--against` a target follows a `303`, so a case can't see `SeeOther`.], [14], [0.940.0],
      [5270], [A run `--against dev` emits the remote retry helper and the in-process one under the same name, so the shop's `system` suites fail `tsc`.], [14], [0.940.0],
      [5271], [Against a target, an `Oidc` case fails at run time with a message about an in-process Worker, rather than being refused as unsupported.], [14], [0.940.0],
      [5272], [`--smoke` passes `RequestHeaders` to a streamed upload route, which takes `UploadHeaders`.], [14], [0.940.0],
      [5274], [A case can't claim by name that a function refused its `requires`: `violates` takes only an agent's rules.], [13], [0.940.0],
      [5281], [`--coverage` doesn't count lines that run inside a `system` case's in-process Workers.], [13], [0.940.0],
      [5438], [A comparison or `?` failure prints a record as JSON, where an observation failure prints it as Bynk would.], [2], [1.0.0],
      [5437], [`Val` of a record with a `File` field leaves the file's bytes undefined, so `--smoke` faults on a `@multipart` route.], [14], [1.0.0],
    )
  ],
  caption: [Issues found while writing the book, and fixed before it was finished.],
)
