#import "../template.typ": code-listing, compiler-message, lead-in
#import "../metadata.typ": book-meta

// Lines from..to of a snippet file (`from` counted from 0, `to` exclusive),
// without the leading tabs they all share, so an excerpt from inside an agent
// isn't printed far to the right.
#let source-lines(path, from, to) = {
  let lines = read(path).split("\n").slice(from, to)
  let depth(l) = l.len() - l.trim("\t", at: start).len()
  let shared = calc.min(..lines.filter(l => l.trim() != "").map(depth))
  lines.map(l => if l.trim() == "" { l } else { l.slice(shared) }).join("\n")
}

// The lines of a quoted run from the first line equal to `first` through the
// first line after it equal to `last`. The gate checks the whole transcript;
// the page prints the part the text is about.
#let run-lines(path, first, last) = {
  let lines = read(path).split("\n")
  let start = lines.position(l => l == first)
  let end = start + lines.slice(start).position(l => l == last)
  lines.slice(start, end + 1).join("\n")
}

#let shop = "../snippets/chapter-03/shop/"

= Choosing the rung <choosing-the-rung>

In a TypeScript project a claim about the code has one home: a test file.
Whether the claim is about one value, every value, or the order in which a
service calls its collaborators, it becomes an `it` block, and it is checked
when that block runs, against the inputs the block chose. Where the file sits
(a `unit` folder, an `e2e` folder) is decided by the tooling the test needs,
not by what the claim says.

A Bynk claim has six homes, and the home decides who checks it, against what,
and how often. Some homes are in `tests/`; others are in the source, beside the
code they constrain, and every test that runs that code checks them. Choosing
the home is most of the skill of testing in Bynk. This chapter is the map:
the rest of the book takes one rung at a time.

== Five claims in one file <ix-03-five-claims-in-one-file>

#lead-in[
Here are five things worth knowing about the shop's orders and stock, tested
the way a TypeScript project would test them, with vitest and fast-check:
]

#code-listing(
  [Five claims about orders, in vitest],
  read("../snippets/chapter-03/conventional.test.ts"),
  lang: "typescript",
)

This is good testing. The two properties generate their inputs, so they say
something about every order line, not one. But look at what each test
actually covers. The first checks one total. The two properties check `total`
when the suite runs and at no other time; a call to `total` from anywhere else
in the suite is checked by nothing. The `Order` test proves that one path,
cancel then confirm, leaves a cancelled order cancelled; a new handler that
moves a cancelled order back to placed is covered only if someone writes a
second test for it. The `Inventory` test proves that one reservation, of three
from two, is refused; a later handler that forgets the guard can drive the
stock below zero with every test green.

The shop states the same five claims, and not one of them is in the same
place as another.

== The ladder <ix-03-the-ladder>

Bynk's testing is one predicate surface. The `expect` in a case, the `ensures`
on a function, the `invariant` on an agent and the body of a `property` are the
same kind of expression: a pure `Bool`, with `is` and `implies`. What changes
from rung to rung is the subject the predicate is about, and who supplies
it.#footnote[
  The Bynk Book, “The testing philosophy”, names the same climb in finer
  steps: value, domain, call, snapshot, step, interaction, history. This book
  folds interactions and snapshots into the `case` rung, where they are
  written, and gives them chapters 8 and 10.
]

#figure(
  block(width: 100%)[
    #set text(size: 8.7pt, hyphenate: false)
    #set par(justify: false, leading: 0.6em, first-line-indent: 0pt)
    #table(
      columns: (0.8fr, 1.1fr, 1.2fr, 1.5fr),
      inset: (x: 0.55em, y: 0.52em),
      stroke: (x, y) => if y == 0 { (bottom: 0.8pt + rgb("#4b44d6")) } else { none },
      table.header(
        text(weight: "semibold")[Rung],
        text(weight: "semibold")[Written as],
        text(weight: "semibold")[About],
        text(weight: "semibold")[Checked],
      ),
      [Case], [`case`, `expect`], [Values you chose], [When the case runs],
      [Contract], [`requires`, `ensures` on a `fn`], [One call], [At every call in a test build, and, where the runner can reach it, against generated arguments],
      [Property], [`property`, `for all`], [A domain of values], [Against generated values, on every run],
      [Invariant], [`invariant` on an agent], [One committed state], [At every commit, in tests and in production],
      [Transition], [`transition` on an agent], [A move between two states], [At every commit after the first, in tests and in production],
      [History], [`for all run: History[A]`], [A run of handler calls], [Against generated runs, driven through the real handlers],
    )
  ],
  caption: [The six rungs. The subject widens from one value to a whole run.],
)

The rungs fall into two kinds. A case, a property and a history are _run_:
they live in `tests/`, and each checks its claim when it runs and at no other
time. A contract, an invariant and a transition are _always on_: they are
declared in the source, and every test that reaches the code they guard checks
them, as do the runner's own generated attacks and, for invariants and
transitions, every commit in production. A claim on an always-on rung makes
every other test stronger. A claim on a run rung makes one test.

That gives the order in which to ask where a claim goes. Try the always-on
rungs first, and climb to a run rung only when the claim can't be said there.

== One result of a function: a contract <ix-03-contract>

The claim that `total` refuses an order only when it comes to more than
100,000.00 is about one call: given these arguments, this result. That is what
an `ensures` says.

#lead-in[
`total`, in `shop.orders`:
]

#code-listing(
  [`total`, with its contract],
  source-lines(shop + "src/shop/orders.bynk", 79, 85),
  lang: "bynk",
)

`result` is the value the function returns, and `implies` reads as it does in
English. In a test build, each `ensures` is checked on the way out of every
call, so every case that places an order (eight of them
in `tests/shop/orders.bynk`) checks both clauses for
its own order, without saying so. The deploy build strips the check, so it costs nothing in
production. Chapter 6 takes contracts in full.

The runner does more than guard calls. For a contracted function it can reach,
it generates arguments, discards those that fail a `requires`, calls the
function, and checks every `ensures`: the property you would otherwise have
written, run for free.

#lead-in[
The fake processor in `shop.payments` is contracted in the same way:
]

#code-listing(
  [`fakeCharge`, with its contract],
  source-lines(shop + "src/shop/payments.bynk", 64, 72),
  lang: "bynk",
)

#lead-in[
Nobody wrote a test called `contract fakeCharge`, but the run has one:
]

#code-listing(
  [The payments suite, run],
  run-lines("../snippets/chapter-03/test-run.txt", "shop.payments:", "  ✓ contract fakeCharge"),
  lang: "text",
)

That last line is the runner's attack on all three `ensures`, with the
`requires` keeping its generated charges positive. There is no
`contract total` line. At #book-meta.bynk-version the runner attacks only a
function whose parameters are all primitive or refined types, and `total`
takes a record, so its contract is checked at the calls the tests make and nowhere
else. Nothing in the run says so (#5214). That is why the shop keeps its two
properties over `total`, below: they still generate order lines.

== Every value, related: a property <ix-03-property>

Some claims about a pure function can't be an `ensures`, because no single
call can see them. "A smaller order is accepted whenever a larger one is" is
about two calls and how their arguments relate.

#lead-in[
In `tests/shop/orders.bynk`:
]

#code-listing(
  [A claim relating two calls],
  source-lines(shop + "tests/shop/orders.bynk", 240, 246),
  lang: "bynk",
)

This is the fast-check property from the start of the chapter, and it stays a
property. The test is whether the claim needs more than one call: if it does
(a monotonicity, a round trip, an independence such as "the total doesn't
depend on the sku"), it belongs here. If it is about one call's result, it is
an `ensures` waiting to be written. Chapter 5 takes properties in full,
including what the generator draws from a refined type and how a
counterexample shrinks.

== Every state of an agent: an invariant <ix-03-invariant>

"Stock never goes negative" isn't about a call at all. It is about every state
an `Inventory` can be in, whichever handler put it there.

#lead-in[
So it sits on the agent, in `shop.inventory`:
]

#code-listing(
  [The stock's invariant],
  source-lines(shop + "src/shop/inventory.bynk", 58, 68),
  lang: "bynk",
)

The invariant is checked against the state each handler is about to commit,
and a commit that breaks it faults instead of being stored. The vitest test
proved that one reservation was refused; the invariant holds for every
handler the agent has, and for one added next year. It holds in production
too, where a handler that forgot its guard fails at the commit rather than
persisting a negative balance. Chapter 2 shows how to test the invariant
itself, with `violates`.

== Every move: a transition <ix-03-transition>

"A cancelled order stays cancelled" is about two states, the one before a
commit and the one after.

#lead-in[
On the `Order` agent, in `shop.orders`:
]

#code-listing(
  [The order's transitions],
  source-lines(shop + "src/shop/orders.bynk", 103, 115),
  lang: "bynk",
)

A `transition` is an invariant over `old` and `new`, checked at every commit
after the first. The vitest test drove one path into a cancelled order and
out again. The transition refuses every path out, from every handler, in
every test and in production, and no test had to be written for it.

== Every run: a history <ix-03-history>

The top rung judges a whole run of an agent's handler calls. The runner starts
a fresh agent, calls its real handlers with generated arguments, and hands the
property the list of steps it took. Each step carries the call that made it,
and the state before and after.

#lead-in[
In `tests/shop/inventory.bynk`:
]

#code-listing(
  [A claim over every run],
  source-lines(shop + "tests/shop/inventory.bynk", 182, 187),
  lang: "bynk",
)

This claim needs the run because it names the call: stock may fall, but only
when `reserve` made it fall. A transition sees `old` and `new` and nothing
else, so it can't say which handler moved them. A history can, and it can say
"before" with `run.upTo(s)`, which a transition can't either.

That gives the test for a history. If its predicate mentions only `s.old` and
`s.new`, it is a transition, and it is weaker as a history: a sample in the
test run instead of a rule at every commit. By that test the shop's two
`History[Order]` properties, from the guide's chapter 6, are transitions
written as samples. Chapter 11 takes histories in full, and what a run can and
can't prove.

== A named scenario: a case <ix-03-case>

What is left for a case is what the other rungs can't say: one scenario, with
the values and the collaborators' answers you chose, and a claim about what
happened.

#lead-in[
In `tests/shop/orders.bynk`:
]

#code-listing(
  [A scenario],
  source-lines(shop + "tests/shop/orders.bynk", 172, 181),
  lang: "bynk",
)

No contract or invariant can say this. The claim is about a particular
interleaving: the payment succeeded, the sweeper had already given the stock
back, and the order must be rejected rather than oversold. The stubs set that
world up; the `expect`s check what the handler did in it, including what it
didn't emit. Cases are also where a specific witnessed value belongs, the
`expect r is Ok("fake_o1")` a reader can check by eye, even when a contract
already covers it. Chapters 1 and 2 are about cases; chapters 7 to 9 are about
the collaborators around them.

== A test that repeats a contract <ix-03-repeats>

A claim belongs on one rung. Written twice, it is checked twice, and kept in
step twice, for nothing.

#lead-in[
This is the first property a fast-check user writes for the fake processor:
]

#code-listing(
  [A property that restates a contract],
  read("../snippets/chapter-03/restates/tests/shop/restates.bynk"),
  lang: "bynk",
)

It passes, and it adds nothing: it is `declines_over_the_limit` word for word,
and the runner already attacks that clause as `contract fakeCharge`. Delete it. If a reader should see the limit, keep a
case for one specific value instead, as the payments suite does with "a charge
over 1,000.00 is declined".

Bynk has a diagnostic for this, `bynk.contract.restated_by_test`, and the rule
it enforces is the one to follow. At #book-meta.bynk-version the check is
narrower than the rule. It fires only on a case that binds a call with `let`
and then restates an arithmetic clause, so it never sees a property, and it
never sees a clause written with `is`, which every contract in the shop is.
This property compiles cleanly (#5213). The guide's chapter 6 meets the same
rule one rung up, where `bynk.history.restates_invariant` refuses a history
property that only repeats an invariant.

== Choosing <ix-03-choosing>

Put together, the questions to ask of a claim, in order, are these.

+ Is it about one result of a pure function, for any arguments? Write an
  `ensures`, and a `requires` if some arguments make no sense.
+ Is it about every state an agent can be in? Write an `invariant`.
+ Is it about every move from one state to the next? Write a `transition`.
+ Does it relate several values or calls of a pure function? Write a
  `property`.
+ Does it need to know which handler ran, or what came before? Write a
  history property.
+ Otherwise it is a scenario, or a value worth showing. Write a `case`.

The first three are always on, so they come first. The questions also run the
other way: when a case keeps being copied with different values, it is a
property trying to get out; when a property is about one result, it is a
contract; when a history mentions only `old` and `new`, it is a transition.

The book follows the ladder. Chapters 1 and 2 take the case. Part II takes values,
domains and contracts. Part III goes back to the case and its collaborators,
which is where most of a suite's code is. Part IV takes state, steps and
histories, and the whole system. Part V asks whether the suite you have built
would notice a bug.

== What it costs <ix-03-what-it-costs>

The always-on rungs are not free. A contract runs at every call in a test
build, so an expensive `ensures` slows every suite that reaches it. An
invariant or transition runs at every commit in production, so it must be
cheap, and breaking one is a fault: the caller gets a `500` and nothing it can
act on. That is right for a bug and wrong for anything a customer can cause,
which is why `Order.cancel` returns `Err(NotPlaced)` instead of leaning on a
transition.

The higher rungs sample. A property and a history check a bounded number of
generated inputs, and a green run says that the runner found no
counterexample, not that there is none. And the runner's reach is uneven at
#book-meta.bynk-version: it attacks some contracts and not others, and doesn't
tell you which, so look for the `contract` line in the run before relying on
one.

None of this replaces deciding what the claim is. The ladder tells you where a
claim goes once you can state it; the next chapter starts on the values a
claim is about.
