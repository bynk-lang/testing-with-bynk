#import "../metadata.typ": book-meta

// One row per rung, then one per tool the later chapters add, each with the
// chapter that teaches it. Chapter 3's table is the source for the rungs.

= Appendix: The ladder, rung by rung <cheat-sheet>

A claim goes on the lowest rung that can say it. Try the always-on rungs
first: a contract, an invariant or a transition is checked by every test that
reaches the code, and the last two by every commit in production. Climb to a
run rung, a case, a property or a history, only when the claim can't be said
there.

#figure(
  block(width: 100%)[
    #set text(size: 8.7pt, hyphenate: false)
    #set par(justify: false, leading: 0.6em, first-line-indent: 0pt)
    #table(
      columns: (0.85fr, 1.3fr, 1.55fr, 1.6fr, 0.5fr),
      inset: (x: 0.55em, y: 0.52em),
      stroke: (x, y) => if y == 0 { (bottom: 0.8pt + rgb("#4b44d6")) } else { none },
      table.header(
        text(weight: "semibold")[Rung],
        text(weight: "semibold")[Written as],
        text(weight: "semibold")[Use it when the claim is about],
        text(weight: "semibold")[Checked],
        text(weight: "semibold")[Chapters],
      ),
      [Contract], [`requires`, `ensures` on a `fn`], [One result of a pure function, for any arguments], [At every call in a test build; attacked with generated arguments where the runner can draw them], [3, 6],
      [Invariant], [`invariant` on an agent], [Every state an agent can be in], [At every commit, in tests and in production], [3, 11],
      [Transition], [`transition` on an agent], [Every move from one state to the next], [At every commit after the first, in tests and in production], [3, 11],
      [Property], [`property`, `for all`], [Several values or calls of a pure function, related], [Against generated values, on every run], [5],
      [History], [`for all run: History[A]`], [Which handler ran, or what came before], [Against generated runs, driven through the real handlers], [11],
      [Case], [`case`, `expect`], [A named scenario, or a value worth showing], [When the case runs], [1, 2],
    )
  ],
  caption: [The rungs, in the order to try them.],
)

The questions also run the other way. A case copied with different values is
a property trying to get out. A property about one result is a contract. A
history that mentions only `old` and `new` is a transition.

#figure(
  block(width: 100%)[
    #set text(size: 8.7pt, hyphenate: false)
    #set par(justify: false, leading: 0.6em, first-line-indent: 0pt)
    #table(
      columns: (1.6fr, 2.1fr, 0.5fr),
      inset: (x: 0.55em, y: 0.52em),
      stroke: (x, y) => if y == 0 { (bottom: 0.8pt + rgb("#4b44d6")) } else { none },
      table.header(
        text(weight: "semibold")[To],
        text(weight: "semibold")[Write],
        text(weight: "semibold")[Chapter],
      ),
      [Claim an error], [`expect r is Err(…)`], [2],
      [Claim a fault], [`expect <call> faults`], [2],
      [Claim a refusal by name], [`expect <call> violates <rule>`], [2],
      [Use a value whose details don't matter], [`Val[T]`, or `Val[T](…)` to pin one], [4],
      [Stand in for a collaborator], [`stub Cap.op(…) returns`, `fails`, `never`, or `after` a delay], [7, 9],
      [Claim a call was made, or wasn't], [`expect Cap.op called …`, `never called`], [8],
      [Read the calls as a value], [`trace(Cap.op)`], [8],
      [Move time], [`advance Clock by <duration>`], [9],
      [Read a payload from a file], [`fixture name = "fixtures/…"`], [10],
      [Start an agent from a stored record], [`seed`], [10],
      [Put rows in, or read rows out of, a database], [`D1.seed`, `D1.peek`], [10],
      [Claim a large value hasn't changed], [`matches snapshot`], [10],
      [Go through the real boundary], [A `system` suite, `Wire(…)`, `by Forged`, `by Stale`, `by Expired`], [12],
      [See what the suites ran], [`bynk test --coverage`], [13],
      [See which changes the suites would miss], [`bynk test --mutate`], [13],
      [Keep documentation honest], [A fence marked `bynk test` in a `---` doc], [14],
      [Feed a pipeline], [`bynk test --format json`], [14],
      [Call every route once], [`bynk test --smoke`], [14],
      [Run against a running system], [`bynk test --against dev`, or a named target], [14],
    )
  ],
  caption: [The tools around the rungs.],
)
