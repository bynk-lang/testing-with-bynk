#import "../metadata.typ": book-meta

// Every diagnostic code a chapter names, with the chapters that name it.
// scripts/check-book-diagnostics.sh keeps the list in step with the chapters;
// snippets/EXPECTATIONS.tsv holds the refusals the gates reproduce.

= Appendix: Diagnostics quoted <diagnostics-quoted>

Each diagnostic a chapter names is listed here with what it refuses, in a
line, and the chapters that meet it. `bynk explain` followed by the code gives
the full explanation and an example, for the release installed. The lines
below describe the codes at #book-meta.bynk-version.

#figure(
  block(width: 100%)[
    #set text(size: 8.7pt, hyphenate: false)
    #set par(justify: false, leading: 0.6em, first-line-indent: 0pt)
    #table(
      columns: (1.45fr, 2.3fr, 0.5fr),
      inset: (x: 0.55em, y: 0.52em),
      stroke: (x, y) => if y == 0 { (bottom: 0.8pt + rgb("#4b44d6")) } else { none },
      table.header(
        text(weight: "semibold")[Code],
        text(weight: "semibold")[What it refuses],
        text(weight: "semibold")[Chapters],
      ),
      [`bynk.codegen.tsc_failed`], [The TypeScript generated for a program that checked doesn't type-check: a compiler bug, not the program's.], [1],
      [`bynk.contract.restated_by_test`], [A test repeats a function's `ensures`, which every call already checks.], [3, 6],
      [`bynk.expect.faults_not_effect`], [`faults` is given a value rather than the effectful call that could throw.], [2],
      [`bynk.expect.outside_case`], [`expect` is used outside a `case`, where no runner can report it.], [1],
      [`bynk.fixture.missing_file`], [A `fixture` names a file that isn't in `fixtures/`.], [10],
      [`bynk.history.restates_invariant`], [A history property only repeats an agent's `invariant` or `transition`.], [3, 11],
      [`bynk.observe.not_a_seam`], [An observation names something the unit doesn't consume as a capability.], [8],
      [`bynk.parse.clause_after_statement`], [A `stub` or `env` comes after a statement instead of at the top of the case.], [7],
      [`bynk.parse.expected_token`], [The parser needed one particular token, here because a stub was given a body.], [7],
      [`bynk.property.restates_refinement`], [A property only asserts what its binding's refined type already guarantees.], [5],
      [`bynk.stub.after_type`], [A stub's `after` delay is a bare number, not a `Duration`.], [9],
      [`bynk.stub.agent_stub`], [An agent operation is stubbed with something other than `faulted` or `unreachable`.], [7],
      [`bynk.stub.rhs_type`], [A stub returns a value of a type the operation doesn't declare.], [7],
      [`bynk.test.advance_not_duration`], [`advance Clock by` is given a bare number, not a `Duration`.], [9],
      [`bynk.test.expired_needs_bearer_route`], [`by Expired` is used on a route with no token to expire.], [12],
      [`bynk.test.forged_needs_system`], [A bad-credential principal such as `by Forged` is used below `system`.], [12],
      [`bynk.test.peek_write`], [A `D1.peek` handle is asked to write.], [10],
      [`bynk.test.seed_after_use`], [An agent is seeded after it has already served a call in the case.], [10],
      [`bynk.test.seed_read`], [A `D1.seed` handle is asked to read.], [10],
      [`bynk.test.snapshot_in_property`], [A snapshot is taken in a `property`, which has no single value to store.], [10],
      [`bynk.test.snapshot_needs_unit_suite`], [A snapshot is taken outside a `unit` case of a unit suite.], [10],
      [`bynk.test.wire_needs_system`], [`Wire(…)` raw text is sent below `system`, where there is no real boundary.], [12],
      [`bynk.tier.cross_context_needs_system`], [A case below `system` reaches another context's service without a stub.], [7],
      [`bynk.types.example_violates`], [A type's `@example` doesn't satisfy the type's own refinement.], [4],
      [`bynk.val.literal_violates`], [A pinned `Val[T](…)` literal breaks `T`'s refinement.], [4],
      [`bynk.val.needs_pin`], [A bare `Val[T]` can't fabricate the type, as for a `Matches` pattern, and needs a pin or an `@example`.], [4],
      [`bynk.val.outside_test`], [`Val` is used outside test code.], [4],
      [`bynk.val.pin_unsupported`], [A pin is given for a sum, record or opaque type, which takes none.], [4],
    )
  ],
  caption: [Diagnostics the chapters name.],
)
