#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"

= Steps and histories <steps-and-histories>

An agent is a value that changes. Most of the book's claims have been about
single moments: what a call returned, what the agent held afterwards. This
chapter is about claims over its whole life: what every commit must respect,
and what must hold across any sequence of calls. Bynk splits the first kind,
which the code carries, from the second, which the runner tests by
generating sequences. The chapter ends on what generating sequences can't do.

== Model-based testing in fast-check <ix-11-model-based-testing-in-fast-check>

#lead-in[
The nearest thing in TypeScript is fast-check's model-based testing, here
against the inventory:
]

#code-listing(
  [Commands and a model, in fast-check],
  read("../snippets/chapter-11/conventional.test.ts"),
  lang: "typescript",
)

It is powerful, and it is a second program. Each command restates what the
real handler does to a model, and the model can be wrong in the same way as the
code. The order ids come from a pool of three because the author knew that
`release` only means something for an order that `reserve` held. That
knowledge lives in the test, and it matters: this chapter's last sections
come back to it.

== Claims a commit carries <ix-11-claims-a-commit-carries>

The shop's `Order` agent has four rules about how an order may move.

#lead-in[
They are declared on the agent, as transitions:
]

#code-listing(
  [The order's transitions],
  source-between(
    read(shop + "src/shop/orders.bynk"), "transition rejected_is_final:",
    last: "\t\told.line is Some(_)",
  ),
  lang: "bynk",
)

A `transition` is a claim about one step: `old` is the state the last commit
left, and `new` is the state this commit would write. The runtime checks every
transition before it writes, at every commit after the agent's first, and a
commit that breaks one faults with an `InvariantViolation` instead of being
written. The inventory's `invariant` is the same idea for one state: stock is
never negative.

These are tests you never write. Every case in every suite that drives an
order, at every tier, checks all four, because every case commits. A handler
added next year that cancels an opened order fails as soon as a case calls it
on an opened order, in whatever suite that case is in. Chapter 2 showed how a case claims a
refusal by name, with `violates`. Production checks the same rules, so a
broken handler faults there rather than storing an order that has broken one.

What a transition can read is limited to keep that check cheap. It reads the
agent's fields, a `Map` or `Set` only as far as its `size()`, and nothing
outside the agent. It doesn't know which handler ran.

== One step or many <ix-11-one-step-or-many>

The last two rules used to be history properties in the shop's tests: random
runs of `Order`'s handlers, checked step by step. Each compared only a step's
`old` and `new` state, so each was a transition written the long way round,
and checked only on the runs the runner happened to generate.

#lead-in[
With the transitions declared, a property that says one of them again is
refused. This one repeats `cancelled_is_final`:
]

#code-listing(
  [A history that restates a transition],
  read("../snippets/chapter-11/restates/tests/shop/history.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.history.restates_invariant] Error: history property `a cancelled order
stays cancelled` merely re-checks a guarantee agent `Order`'s
`invariant`/`transition` already enforces on every reached state \
Note: a history property earns its keep by asserting a cross-step protocol,
not by restating a per-state invariant
]

A property that repeats either of the last two transitions is refused in the
same way, alternative, payload pattern and all. But the check compares the two
as they are written. Write `Cancelled | Placed` where the transition says
`Placed | Cancelled`, and the property is accepted, and is just as redundant.

That gives the rule for choosing. A claim that needs only `old` and `new`
belongs on the agent, as a `transition`. A claim that needs to know which
handler ran, or what happened earlier in the run, is a history property.

== Driving a run <ix-11-driving-a-run>

`for all run: History[Inventory]` asks the runner for runs of the inventory:
up to sixteen calls, each handler chosen at random and each argument drawn
from its parameter's type, sixty runs a property. Each run starts from a
fresh agent and goes through the real handlers, with the real invariant. `run`
is a `List` of steps, and each step carries the call, whether it was
committed, and the `old` and `new` state.

#lead-in[
The inventory's first three properties need the call, so they can't be
transitions:
]

#code-listing(
  [Which handlers may move the stock],
  source-between(
    read(shop + "tests/shop/inventory.bynk"), "property \"only a reservation takes stock out of what is available\"",
    after: "property \"committing a hold sells it without touching what is available\"",
  ),
  lang: "bynk",
)

A step carries the agent's `Cell` fields, not its `Map` of holds, so the
claims are about `available`. The comment before the third property is about
the limit this chapter ends on.

#lead-in[
The fourth needs the run before the step, through `run.upTo(s)`:
]

#code-listing(
  [Stock is never made from nothing],
  source-between(
    read(shop + "tests/shop/inventory.bynk"), "property \"stock is never made from nothing\"",
  ),
  lang: "bynk",
)

Stock comes in from restocks and deliveries, and nowhere else. A reservation
moves it into a hold, and a release or a sale moves it out again. However the
handlers interleave, what is available after a step can't exceed what came
in up to and including that step, counting a delivery the queue repeats once,
as `receive` does. No single step shows that. It is a claim
about the run.

== A run that finds a bug <ix-11-a-run-that-finds-a-bug>

#lead-in[
Break the sweeper so that it returns stale holds to stock without removing
them:
]

#code-listing(
  [`releaseStale` keeps the holds it releases],
  read("../snippets/chapter-11/stale-twice.diff"),
  lang: "diff",
)

#lead-in[
The cross-step property finds it, and so does a case:
]

#code-listing(
  [The sweeper, releasing twice],
  source-between(
    read("../snippets/chapter-11/stale-twice.txt"), "  ✗ stock is never made from nothing",
    last: "    reproduce:",
  ),
)

The run was shrunk to four calls: stock one unit, reserve it, and sweep twice.
The second sweep finds the same hold and returns its unit again, so two units
are available after only one came in. The other three properties pass, because
every step in that run is one they allow: `releaseStale` may put stock back.
Only a claim across the run sees that it was put back twice.

The `reproduce` line passes the seed back, as chapter 5 showed for
properties, so the same run can be driven again on another machine.

== What a sample can't show <ix-11-what-a-sample-cant-show>

#lead-in[
Now break `commit` instead, so that it sells a hold without removing it:
]

#code-listing(
  [`commit` keeps the hold it sells],
  read("../snippets/chapter-11/keeps-hold.diff"),
  lang: "diff",
)

That is a bug of the same kind in a different handler: stock that was sold
can be released again, and sold twice.

#lead-in[
This time only the case notices:
]

#code-listing(
  [A sold hold, released again],
  source-between(
    read("../snippets/chapter-11/keeps-hold.txt"), "  ✗ a committed hold is sold",
    last: "    at tests/shop/inventory.bynk",
  )
    + "\n"
    + source-between(
      read("../snippets/chapter-11/keeps-hold.txt"), "  ✓ only a reservation takes stock out of what is available",
      last: "  ✓ stock is never made from nothing",
    ),
)

The runs can reach the bug. When the runner draws a call's argument, half the
time it reuses a value of the same type drawn earlier in the run, so a
`commit` or a `release` can name the order an earlier `reserve` held, as the
fast-check test at the start of the chapter arranged with its pool of three
ids. Reaching it still takes three calls in line: a `reserve` that succeeds, a
`commit` of that order, and a `release` of it. Sixty runs of up to sixteen
calls make that sequence possible, not common.

And the cross-step property would pass even if every run lined up. It counts
what came in, not what was sold: restock ten, reserve three, commit, release,
and ten are available out of ten stocked. To see this bug a property has to
count sales, and a step's `old` and `new` carry only the inventory's `Cell`
fields, `available` and not the holds, so it would have to work the sales out
from the calls. A property that reaches a bug and doesn't look at it is no
better than one that never reaches it.

The runner does say when a sample missed a handler altogether. When a handler
that can write state was generated but none of its steps changed the agent's
state in any run, the report says so under the `✓` line. In the sweeper's
run above, one property drew more than sixty commits and none of them found a
hold to sell:

#code-listing(
  [A handler the runs never saw change anything],
  source-between(
    read("../snippets/chapter-11/stale-twice.txt"), "  ✓ only a reservation takes stock out of what is available",
    last: "    passed after",
  ),
)

That property is about `reserve`, so it loses nothing. For a property about
selling, the same note would mean its green run said nothing about sales.

So keyed protocols whose effect a step can't see, such as selling a hold,
are cases: the shop's case for a committed hold names `o1` in all three
calls, and checks the level afterwards. A history property is the right tool
when the claim is about what a step can see. Read a passing history property
together with the question of whether its runs could have reached the bug,
and whether its claim could have seen it.

== Driven, never fabricated <ix-11-driven-never-fabricated>

A history is never built from generated states. The runner could draw an
`Inventory` record directly, as `Val` draws an `OrderLine`, but a drawn state
need not be reachable. `available` of minus five is a valid `Int`, and no
sequence of handler calls reaches it. Properties over drawn states would fail
on states that can't happen, and pass on the ones that can only by luck.

So every state in `run` is one the real handlers reached from a fresh agent.
When a case does need a state no handler reaches, such as a record a bad
migration left, it says so with `seed` (chapter 10), and it is one case, not
a generator.

== What it costs <ix-11-what-it-costs>

A transition is a production check. It is cheap, but it runs on every commit,
and a refusal is a fault the caller sees as a 500. That is the right answer
for a rule the handlers should never break. For a rule a caller can break, such
as reserving more than is available, the handler should check it and return
an error.

A history property costs sixty runs of up to sixteen calls each, every time
the suite runs. That is small for the inventory and grows with the agent's
handlers. A failure gives a seed and a shrunk run, which is as good a
reproduction as any case.

The larger cost is the one in the last section but one. A history property is
evidence only about the runs it drew and the state its steps can see. Pair
each history property with cases for what the steps can't see, and say in a
comment which branches the cases cover.

The fast-check model at the start of the chapter would have caught
`keeps-hold`: its ids come from a pool, so a release names a committed order,
and its `Release` compares the real level with the model's. That is what the
second program buys, for the price of writing and keeping it.
