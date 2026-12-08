#import "../template.typ": code-listing, compiler-message, lead-in
#import "../metadata.typ": book-meta

// Lines from..to of a snippet file (`from` counted from 0, `to` exclusive),
// without the leading tabs they all share.
#let source-lines(path, from, to) = {
  let lines = read(path).split("\n").slice(from, to)
  let depth(l) = l.len() - l.trim("\t", at: start).len()
  let shared = calc.min(..lines.filter(l => l.trim() != "").map(depth))
  lines.map(l => if l.trim() == "" { l } else { l.slice(shared) }).join("\n")
}

#let shop = "../snippets/shop/"

= A claim is a predicate <claim-is-a-predicate>

A test makes a claim about the code: after this, that is true. A TypeScript
test framework gives you two things to make the claim with. One is structure:
`describe` and `it`, hooks to set up and tear down, and the conventions that
decide which files are tests. The other is a matcher library: `toBe`,
`toEqual`, `toMatchObject`, `toContain`, `toBeGreaterThan` and a few dozen
more, each a small function that knows how to compare one kind of thing and
how to explain itself when the comparison fails.

Bynk keeps the structure, in a smaller form, and drops the matchers. A claim
is an ordinary Boolean expression, written with the same operators as the
code it tests. This chapter is about that: how a suite is laid out, what
`expect` accepts, what a failure tells you, and why `expect` can't leave a
test.

== A suite in vitest <ix-01-a-suite-in-vitest>

#lead-in[
Here is the start of a vitest suite for the shop's stock, as a TypeScript
project would write it:
]

#code-listing(
  [Stock, in vitest],
  read("../snippets/chapter-01/conventional.test.ts"),
  lang: "typescript",
)

Most of this file is plumbing. `beforeEach` builds a fresh `Inventory` over
fresh storage, so one test can't see another's stock. The nesting of
`describe` blocks is the only grouping there is. And each claim is a matcher
chosen to fit the value: `toMatchObject` for a result whose shape matters,
`toEqual` for one whose every field does, `toBe` for a number,
`toBeGreaterThanOrEqual` for a bound.

== Suite and case <ix-01-suite-and-case>

#lead-in[
Claims like these about the shop's stock, from `tests/shop/inventory.bynk`:
]

#code-listing(
  [The start of the inventory suite],
  source-lines(shop + "tests/shop/inventory.bynk", 0, 24),
  lang: "bynk",
)

`suite shop.inventory` says which context the file tests. Everything that
context declares is in scope: the `Inventory` agent, its services, and what
it takes from `shop.values`, such as `skuFrom` and `orderIdFrom`. There is no
import to keep in step with the source, and no build step before the test can
see it. A suite's `consumes` line names anything else it needs: here the
platform's `Clock`, which a later case in the file stubs.

A `case` is a named block of statements, run in order. `let x <- …` runs an
effect and binds its result, as it does in a handler; `let _ <- …` runs one
for what it does. The block's name is what the run prints, so name the
behaviour, not the method.

Each case starts from nothing. An agent a case calls has fresh, empty storage,
so the first case's restock of `TST-0001` is invisible to every other case,
even one that uses the same sku. That is the `beforeEach` gone: isolation is
the runner's job, not the suite's. The shop gives each case its own sku
anyway, which makes a case easier to read on its own.

There is no nesting. A suite is one context and one file, and a context with
more to say gets more files: the orders context has a suite for its handlers,
`tests/shop/orders.bynk`, and a `system` suite in a file of its own. Inside a
file, comments do the grouping.

== The claim is the expression <ix-01-the-claim-is-the-expression>

`expect` takes one expression of type `Bool`. That is the whole of its
grammar. `expect mid == 7` claims that `mid` is 7; `expect held is Ok(_)`
claims that the reservation succeeded, whatever it carried. The predicate is
the same kind of expression you write in an `if`, so the vocabulary of claims
is the vocabulary of the language.#footnote[
  The Bynk Book's testing reference, “`expect`”.
]

So the matchers become operators and patterns:

#figure(
  block(width: 100%)[
    #set text(size: 8.7pt, hyphenate: false)
    #set par(justify: false, leading: 0.6em, first-line-indent: 0pt)
    #table(
      columns: (1.2fr, 1.6fr, 1.2fr),
      inset: (x: 0.55em, y: 0.52em),
      stroke: (x, y) => if y == 0 { (bottom: 0.8pt + rgb("#4b44d6")) } else { none },
      table.header(
        text(weight: "semibold")[In vitest],
        text(weight: "semibold")[In Bynk],
        text(weight: "semibold")[Where],
      ),
      [`toBe`, `toEqual`], [`expect a == b`], [Here],
      [`toBeGreaterThan` and friends], [`expect a > b`, `<`, `>=`, `<=`], [Here],
      [`toMatchObject`], [`expect r is Ok(_)`, `is Some(v)`], [Here and chapter 2],
      [`toBeUndefined`, `toBeNull`], [`expect r is None`], [`tests/shop/orders.bynk`],
      [`toContain`], [`expect xs.any((x) => x == y)`], [`tests/shop/inventory.bynk`],
      [`toHaveLength`], [`expect xs.count() == n`], [`tests/shop/inventory.bynk`],
      [`toThrow`], [`expect … faults`], [Chapter 2],
      [`toHaveBeenCalledWith`], [`expect Cap.op called once with …`], [Chapter 8],
      [`toMatchSnapshot`], [`expect v matches snapshot "…"`], [Chapter 10],
    )
  ],
  caption: [Matchers and the expressions that replace them.],
)

`==` is structural. Two records are equal when their fields are, two sum
values when they are the same variant carrying equal values. There is no
second, by-reference equality, so `toBe` and `toEqual` have nothing to choose
between. The ledger's suite checks a whole set of totals in one claim,
`expect t == Totals { orders: 1, units: 3, cents: 7500 }`, and a record literal
is all it takes.

`is` takes the place of the partial matchers. A pattern says as much of the
shape as the claim cares about and leaves the rest to `_`. The vitest test
used `toMatchObject({ ok: true })` to say "it worked", and relied on the
result's encoding to do it; `is Ok(_)` says the same about the type.

What the table can't hold is the matchers you would write yourself. A
custom matcher in vitest is a function with a `pass` and a `message`. In Bynk
it is a function that returns `Bool`, and the claim is `expect` of a call to
it. That works, with a cost that the next two sections show.

== Reading a failure <ix-01-reading-a-failure>

#lead-in[
Make some of the stock's claims wrong on purpose. After a reservation of 3
from 10, there are 7 left, not 3; 3 are held, not 4 or 2; and the total is
10, not 9. The third case asks a helper, `accounted`, to make its claim:
]

#code-listing(
  [Claims made wrong],
  read("../snippets/chapter-01/broken/tests/shop/stock.bynk"),
  lang: "bynk",
)

#lead-in[
The run:
]

#code-listing(
  [The run, failing],
  read("../snippets/chapter-01/failures.txt"),
  lang: "text",
)

The first failure is what a comparison reports. The runner shows the claim as
you wrote it, then the claim again with each side replaced by its value,
`7 == 3`, and where it is. Because the claim is an expression the runner
understands, the report needs no matcher to write it. A failed `is` reports
the value it tested, as chapter 2 shows.

The case stopped at its first failure. Its last claim, `expect holding == 4`,
is wrong too, but it never ran, so the report says nothing about it. Put the
claim most likely to explain a failure first.

The second failure says much less. Its claim is two comparisons joined by
`&&`, and at #book-meta.bynk-version a failure reports values only for a
single comparison at the top of the predicate, or for an `is`. For `&&`, `||`
and `implies` it reports the claim and the line, and not which half failed or
what `holding` and `left` were (#5217). The third failure shows the same is
true of a call: `expect accounted(left, holding, 9)` reports no values,
because the runner can't see inside the function.

So write one claim per `expect`. `expect holding == 2` and
`expect left + holding == 10`, on two lines, would each report their own
values. The rule costs nothing, and it is how the shop's suites are written.

One more trap catches almost everyone who breaks a case on purpose to see a
report. Bind a literal and compare it with a different one, as in
`let expected = 7` followed by `expect expected == 3`, and at
#book-meta.bynk-version the build fails, not the case. The TypeScript it emits
compares two different literal types, `tsc` refuses it, and the error is
`bynk.codegen.tsc_failed` (#5215). Give the binding its type,
`let expected: Int = 7`, and the case builds and fails as it should.

== `expect` belongs to a case <ix-01-expect-belongs-to-a-case>

#lead-in[
A vitest suite of any size grows assertion helpers. Here is one, in a Bynk
suite:
]

#code-listing(
  [An assertion helper],
  read("../snippets/chapter-01/assert-helper/tests/shop/stock.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.expect.outside_case] Error: `expect` is only valid inside a `case` body
]

`expect` is a statement of a `case`, and nowhere else, not even a helper in
the same suite. An `expect` can't leak into production because the compiler
won't let it, not because of a lint rule or a naming convention.

There are two ways round it, and one is better. A helper can return the
claim, `fn accounted(…) -> Bool { left + holding == stocked }`, and the case
can `expect accounted(left, holding, 10)`. That compiles, and fails with no
values, as the previous section's third case showed. The better helper builds the subject
and leaves the claim in the case.

#lead-in[
The orders suite has one, used by every case that places an order:
]

#code-listing(
  [A helper that builds, from `tests/shop/orders.bynk`],
  source-lines(shop + "tests/shop/orders.bynk", 126, 133),
  lang: "bynk",
)

A helper like `widgets()` is shared set-up, the job `beforeEach` and a test
factory do in vitest. The claims stay in the cases, one to an `expect`,
where the runner can report them. Chapter 4 replaces even this helper, for
the cases where the order line's values don't matter.

== What it costs <ix-01-what-it-costs>

There is no matcher library to learn, and also none to reach for. The partial
matchers and the custom ones go, and with them the reports they wrote: at
#book-meta.bynk-version a claim whose failure you want explained must be a
single comparison or an `is`. The convention of one claim per `expect` makes
that cheap, but it is a convention, and nothing enforces it.

There is no `beforeAll`, no shared fixture across cases, and no nesting. Each
case starts from empty storage and sets up what it needs, so a case that needs
a long history to get going is long. Helpers that build values carry most of
that; chapter 10 takes up seeding an agent directly.

And a case is a witness. It says that these claims held for these values on
this run. It says nothing about the values it didn't try, or the handlers it
didn't call; chapter 3 is about the rungs that do. The next chapter stays
with cases, and asks what they can claim about things going wrong.
