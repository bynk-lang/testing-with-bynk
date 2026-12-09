#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"

= Claims over a domain <claims-over-a-domain>

A case proves its claim for the values it names. Chapter 4 made those values
cheaper to write, and admitted the cost: `Val[Quantity]` is the quantity 1, and
a case that uses it says nothing about the other 999. When a claim should hold
for every quantity, a case is the wrong tool, however many of them you write.

TypeScript projects reach for fast-check, and it is good at the job: it draws
hundreds of inputs, and when one fails it shrinks it to a small one that still
fails. What it can't do is know what the inputs are. Every arbitrary is a
second description of the domain, written beside the first.

Bynk's `property` draws its inputs from the types, so the domain is described
once. This chapter is about what it draws, how to read a failure, and how to
get the same failure back.

== A property in fast-check <ix-05-a-property-in-fast-check>

#lead-in[
The shop's two claims about `total`, as fast-check properties:
]

#code-listing(
  [Two properties, in fast-check],
  read("../snippets/chapter-05/conventional.test.ts"),
  lang: "typescript",
)

The four arbitraries at the top are the shop's domain again. `fc.integer({ min: 1,
max: 1000 })` is a quantity because someone copied the range from the type,
and it stays one only as long as someone remembers to copy the next change.
If `Quantity` is narrowed to 500, these properties go on drawing quantities the
shop would refuse with a `400`, and testing what `total` does with them.

== A property from the types <ix-05-a-property-from-the-types>

#lead-in[
The same claims in the shop's suite. From `tests/shop/orders.bynk`:
]

#code-listing(
  [Two properties over a line],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "// Claims over every order line, not one.",
    after: "property \"the total does not depend on the sku\"",
  ),
  lang: "bynk",
)

`for all l: OrderLine` binds `l` to a generated line, and the body is the same
`expect` a case uses. There is no arbitrary. A line is a record of a `Sku`, a
`Quantity` and a `Cents`, each type says what it accepts, and the generator is
built from that. Narrow `Quantity` and the next run draws from the narrower
range, with nothing else to edit.

`where more >= l.qty` filters the draws: a tuple that fails it is thrown away
before the body runs, as `fc.pre` throws one away. The fast-check version
needed a precondition for the same reason, but this one is part of the
binding, where a reader looks for it.

The second property is one the type system can't state: that `total` ignores
one of its inputs. A property is the natural home for claims like that, which
relate two calls rather than describe one. Chapter 3 put that as the test for
when a claim belongs here rather than in a contract, and chapter 6 takes the
contract side.

The sku is drawn too, and here the generator does what `Val` can't. A
`for all s: Sku` draws strings from the pattern itself, `"PCQ-2631"` and
`"AAA-0000"` and the rest, by walking the regular expression; the `@example`
plays no part. So a property over a patterned type covers more than the one
value a case would get, and the opaque-type bug of chapter 4 (#5223) doesn't
reach it.

== What the runner draws <ix-05-what-the-runner-draws>

A property runs its body for 100 drawn tuples, boundaries included. The
first draws are not random. Every refined binding has boundary values, the ends of its range, and
the runner tries those first: every binding at its lower bound, then every
binding at its upper bound. Only then does it draw at random, from a seed
chosen for the run.

So a claim that fails at the edge of a range fails on the first or second
case, on every run. That is by design. The edges are where off-by-one errors
live, and a property that only found them by luck would find them on one run
in a hundred. The random draws are for the bugs in the middle.

The Book's testing reference has the full table of what each type draws, from
refined numbers to lists, maps and dates.#footnote[
  The Bynk Book's testing reference, “`property` / `for all` — generative
  tests”.
] For a refined type the rule is simple: the draw stays inside the
refinement, and includes its bounds.

== A property that fails <ix-05-a-property-that-fails>

A wrong claim shows what a failure looks like. Not every line has a total: a
`Cents` holds at most 10,000,000, and 1,000 units at 100,000.00 each would come
to far more.

#lead-in[
Two versions of the wrong claim, in a copy of the shop:
]

#code-listing(
  [Every line has a total (it doesn’t)],
  source-between(
    read("../snippets/chapter-05/broken/tests/shop/lines.bynk"), "property \"every line has a total\" {",
    after: "property \"every line has a total, field by field\"",
  ),
  lang: "bynk",
)

#lead-in[
The run, with the third property in the file left until later:
]

#code-listing(
  [Two counterexamples],
  read("../snippets/chapter-05/failures.txt"),
)

Each failure says how many cases ran before it, the run's seed, the
counterexample, the claim it broke, and a line to paste to see it again.

The field-by-field version failed on its second case, which was the upper
boundary: 1,000 units at the largest price. Then the runner _shrank_ it,
trying smaller values for each binding and keeping any that still failed, and
reports `qty = 19, cents = 624986`. That is a line that comes to 11,874,734
cents, and a reader can see at once why it fails.

It isn't the smallest such line, though. `qty = 17` with the same price also
fails, at 10,624,762. The runner shares a budget of 400 tries across all the
bindings, and with two wide ranges the budget runs out before either is at its
edge (#5226). Read "shrunk" as "smaller", not "smallest". When the exact
boundary matters, a second property with one binding fixed, or a case at the
value you suspect, will find it.

The first version failed after six cases and wasn't shrunk at all, though
the report labels its counterexample "shrunk". It is a whole line drawn at
random. A record binding is drawn as a whole and kept as it was drawn: its
first draw is the line of all-default fields, and it gets no upper boundary
tuple, which is why the first failure took six cases.#footnote[The Bynk
Book's testing reference, “`property` / `for all` — generative tests”.] So when you want a small
counterexample, bind the fields, as the second version does, and build the
record in the body. The claim is the same; only the report differs.

== Getting a failure back <ix-05-getting-a-failure-back>

Each run draws a fresh seed, and prints it only when a property fails. The
reproduce line passes it back: with `--seed 0x5eed`, a run draws
exactly the same tuples, shrinks them the same way, and fails the same way, so a failure that showed up once in CI can be debugged at a desk. This
book's own build uses that: the run above is checked with that seed on every
build, so the counterexamples printed here are the ones the pinned release
finds.

A seed belongs to a version of the suite. Add a property, reorder two, or move
to a release that draws differently, and the same seed draws different values.
In VS Code the Testing view offers to re-run a failed property with its seed,
and to pin the seed to that one test; it shows the pin as stale once the
suite's properties change.

Once the bug is fixed, the property needs no seed: it should pass on every
run. If the failure was at a value you can name, write that value down as a
case too. The property will find it again by chance; the case will find it on
every run, and names the bug in the suite.

== A filter that lets nothing through <ix-05-a-filter-that-lets-nothing-through>

The third property in the broken file is false for every quantity there is.

#lead-in[
From the same file:
]

#code-listing(
  [A claim behind a filter],
  source-between(
    read("../snippets/chapter-05/broken/tests/shop/lines.bynk"), "property \"a quantity over 5,000 is negative\"",
  ),
  lang: "bynk",
)

It passed. A `Quantity` is at most 1,000, so no draw gets past the `where`, the
body never runs, and at #book-meta.bynk-version the runner reports a property
that checked nothing as a pass (#5225). It gives up after a few thousand
discarded draws, and says nothing about how many cases it actually ran.

Nobody writes this property on purpose. They write one whose filter was
satisfiable when it was written, and then the refinement moves. Until #5225 is
fixed, keep filters loose: a `where` should discard some draws, not most. And
when a filter has to be strict, the honest alternative is often a narrower
type. `for all q: Quantity where q > 500` is a property about large
quantities, and a refined type for them would say so and generate only them.

== What doesn’t belong in a property <ix-05-what-doesnt-belong>

Three kinds of claim look like properties and aren't.

A claim the type already makes. `for all q: Quantity { expect q >= 1 }` passes
every time, because the generator only draws quantities. The compiler flags the
plainest cases as `bynk.property.restates_refinement`, but the check is
narrow: at #book-meta.bynk-version it knows only `Positive` and
`NonNegative`, and the one above, over a range, slips through it (#5261). The
book's `chapter-05/restates-range` project holds that claim, and the build
checks that it is still accepted. If the claim is a
refinement, it is proved already.

A claim about one call's result. `total(l)` is `qty * cents` whenever it is
`Ok` is a statement about each call, and it belongs on `total` as an `ensures`.
That is chapter 3's rule, and chapter 6 is about what the runner does with it.

A claim about an agent. `for all` won't generate an `Inventory`: a state that
satisfies every invariant needn't be one any sequence of calls could reach.
Claims about an agent's behaviour are drawn as histories of calls, which is
chapter 11.

== What it costs <ix-05-what-it-costs>

A property costs a hundred runs of its body, which for a pure function such as
`total` is nothing, and for a body that calls an agent or a service starts to
show in the suite's time.

It costs a claim you can state for every input, which is harder than a case.
"The total of three widgets at 25.00 is 75.00" is easy to write and easy to
check by eye. "A smaller order is accepted whenever a larger one is" took
longer to find, and says more.

And it costs trust in the draw. A property proves its claim for the tuples the
runner drew, a hundred tuples with the edges among them, and that isn't
every input. A green run means no counterexample was found. Chapter 13 asks the
sharper question, whether the suite would notice if the code were wrong, and
answers it by changing the code.
