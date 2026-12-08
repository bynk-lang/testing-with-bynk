#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"

= Values you don’t care about <values-you-dont-care-about>

Most of the values in a test are there because the call needs them, not
because the claim is about them. A case about an order being decided once
needs an order id, an owner and a line, but the claim is only about the
second call being refused. Any id would do. Any line would do, as long as it
is a valid one.

A TypeScript suite usually handles this with factories: a function per type
that returns a plausible value, takes overrides for the fields a test cares
about, and keeps a counter so that ids don't collide. The factories become a
small library of their own, with their own bugs, and nothing checks that what
they build is a value the code would accept.

Bynk replaces them with one expression. `Val[T]` is a valid `T` that the test
doesn't care about. This chapter is about what it gives, when one value is
enough and when it isn't, and what a type has to say about itself so that
`Val` can build one.

== Factories in vitest <ix-04-factories-in-vitest>

#lead-in[
Two tests of an order, with the factories a TypeScript project would write:
]

#code-listing(
  [Factories, in vitest],
  read("../snippets/chapter-04/conventional.test.ts"),
  lang: "typescript",
)

`anOrderId` keeps a counter so that two tests never share an order, and
`aLine` gives a default line with any field overridden. Both work, and both
are guesses. `aLine` returns a sku of `"WDG-0001"` because someone typed it;
change the sku format and the factory goes on returning the old one until a
test that reaches the boundary fails. `aLine({ qty: 0 })` type-checks too, so
a test can build a line the shop would refuse with a `400` and then test what
happens to it.

== A value that doesn't matter <ix-04-a-value-that-doesnt-matter>

The shop's tests drive an `Order` agent directly. Each case starts with no
agents at all, so an order in one case can't see an order in another, and the
id a case gives its order makes no difference to the claim.

#lead-in[
From `tests/shop/orders.bynk`:
]

#code-listing(
  [An order whose id doesn’t matter],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "case \"a confirmed order is placed, and can be cancelled once\"",
  ),
  lang: "bynk",
)

`Val[OrderId]` is an `OrderId`: the case can pass it anywhere an `OrderId`
goes, and the compiler checks those uses as it would any other value. What it
says to a reader is that this case would pass with any id at all. Before the
shop's tests used it, this case read `orderIdFrom("o4")`, and the `4` was
there only to keep it apart from cases 1 to 3, which it never needed.

`Val` is a test expression. Written in the shop's source, it is
`bynk.val.outside_test`, so a fabricated value can't leak into the deployed
Worker.#footnote[
  The Bynk Book's testing reference, “`Val[T]` — value fabrication”.
]

== What `Val` gives <ix-04-what-val-gives>

`Val[T]` isn't random. It is one value, chosen from what the type says it
accepts, and the same one every time the case runs. For a refined type that
is the smallest value the refinement allows:

#figure(
  block(width: 100%)[
    #set text(size: 8.7pt, hyphenate: false)
    #set par(justify: false, leading: 0.6em, first-line-indent: 0pt)
    #table(
      columns: (1.3fr, 1.6fr, 1fr),
      inset: (x: 0.55em, y: 0.52em),
      stroke: (x, y) => if y == 0 { (bottom: 0.8pt + rgb("#4b44d6")) } else { none },
      table.header(
        text(weight: "semibold")[Type],
        text(weight: "semibold")[Declared as],
        text(weight: "semibold")[`Val` gives],
      ),
      [`Quantity`], [`Int where InRange(1, 1000)`], [`1`],
      [`Cents`], [`Int where InRange(1, 10000000)`], [`1`],
      [`Label`], [`String where NonEmpty`], [`"x"`],
      [`SkuCode`], [`String where Matches(…) @example("WDG-0001")`], [`"WDG-0001"`],
    )
  ],
  caption: [What a bare `Val` builds for the shop’s value types.],
)

A record gets a `Val` for each field, a sum its first variant, a list or a map
the empty one, and an `Option` `None`; the Book's reference has the full
table. The rows above are checked: `snippets/chapter-04/fabricated` claims each row, and
the book's build runs it. That suite is the one place where these exact values
should appear. A case that relies on `Val[Quantity]` being `1` is a case about
the quantity 1, and should say `1`.

The lower bound is a sensible default, because a boundary is where a bug
usually is. But it is the same boundary every time. A case that uses
`Val[Quantity]` proves its claim for a quantity of 1, and nothing more. The
claims that should hold for any quantity belong in a `property`, which draws
many values from the same space and is the subject of chapter 5.

== Two values that must differ <ix-04-two-values-that-must-differ>

Because `Val` gives one value, two uses of `Val[OrderId]` in a case are the
same id. A case about two orders can't use it for both.

#lead-in[
The comment above the shop's agent cases says so, and this case shows why:
]

#code-listing(
  [Two orders, two ids],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "case \"someone else's order is not shown, nor is one never opened\"",
  ),
  lang: "bynk",
)

The claim is that a second order, never opened, isn't shown. Had both ids been
`Val[OrderId]`, the "fresh" order would be `alice`'s order, and the case would
fail for a reason that has nothing to do with the code. The case names two
ids because the difference between them is part of what it claims.

The comment speaks of the state-machine cases only. The `api` cases further
down the file keep their written ids for now, and one of them must: it
snapshots the placed order, id included, so its id is part of what the
snapshot claims.

== Pinning one <ix-04-pinning-one>

`Val[Quantity](50)` is the quantity 50. It is checked when the test compiles,
so `Val[Quantity](0)` is `bynk.val.literal_violates`, the same check a literal
`0` gets where a `Quantity` is expected. A pin is useful where the case needs
a value of the type in a `let`, with no annotation to give the literal its
type. Where the literal goes straight into a call, the parameter's type
already does that, and the plain literal says the same thing with less.

== One field that matters <ix-04-one-field-that-matters>

The factory's real work was the override: a default line with one field
changed. In Bynk that is a record spread. `{ ...l, qty: more }` is `l` with a
different quantity, and the compiler checks that `qty` is a field of `l`'s
type and that `more` has its type.

#lead-in[
The shop's properties over a line use it. From `tests/shop/orders.bynk`:
]

#code-listing(
  [A line with one field changed],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "property \"the total does not depend on the sku\"",
  ),
  lang: "bynk",
)

The base here is a generated line, which is chapter 5's subject. In a case the
base would be `Val[OrderLine]`, and `{ ...Val[OrderLine], qty: 1000 }` would
be the whole of `aLine({ qty: 1000 })`. At #book-meta.bynk-version that isn't
safe yet, for a reason the next two sections explain, so the shop's cases
still write their lines out, and chapter 1's `widgets()` stays until #5223
is fixed.

== A type that can't build itself <ix-04-a-type-that-cant-build-itself>

`Val` builds a value from the type's refinement. That works for a range or a
length, but not for a pattern: there is no smallest string that matches
`[A-Z]{3}-[0-9]{4}`, and `Val` won't guess. Without help, a bare `Val` of a
`Matches` type is refused.

#lead-in[
A copy of `shop.values` whose `SkuCode` has no example, and a case that asks
for one:
]

#code-listing(
  [A pattern with nothing to build from],
  read("../snippets/chapter-04/needs-pin/tests/shop/codes.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.val.needs_pin] Error: bare `Val[SkuCode]` cannot generate a value for a `Matches` refinement
]

The fix the compiler suggests is a pin, `Val[SkuCode]("WDG-0001")`, which works but puts the
value in every case that needs one. The better answer is the one the shop
takes: say once, where the type is declared, what a value looks like.

#lead-in[
From `src/shop/values.bynk`:
]

#code-listing(
  [A pattern with an example],
  source-between(read(shop + "src/shop/values.bynk"), "type SkuCode", last: none),
  lang: "bynk",
)

`@example("WDG-0001")` is what `Val[SkuCode]` gives, and what any record that
holds a `SkuCode` gets for that field. Unlike the factory's default, it is
checked where it is written, against the refinement, whether or not a test
uses it.

#lead-in[
So when the pattern changes and the example doesn't, the build stops. In this
copy the sku has grown a fifth digit:
]

#compiler-message[
[bynk.types.example_violates] Error: the example "WDG-0001" does not satisfy `Matches`
]

The error points at the example on `SkuCode`, and again at the one on `Sku`,
before any test runs. A factory with the old default would have compiled, and
every test that used it would have built a sku the boundary refuses.

An example changes nothing outside the tests: not what the type accepts, not
its wire format, not the emitted code. It is a witness that the type can be
inhabited, kept next to the type, which is also what `bynk test --smoke` uses
to call a route that takes one (chapter 14).

== An opaque type at #book-meta.bynk-version <ix-04-opaque>

`Sku` is the shop's opaque wrapper over the same pattern, with the same
example. `Val[Sku]` should give `WDG-0001` as well. At #book-meta.bynk-version
it doesn't: for an opaque type, `Val` ignores the refinement and the example,
and builds an internal placeholder, the string `"mock"` (#5223): a value
that bare `Val[String]` would refuse to make. Nothing refuses it here. A pin doesn't help either, since a pin on an opaque type is
`bynk.val.pin_unsupported`.

#lead-in[
Two cases that claim each type's example, run against the shop's
`shop.values`:
]

#code-listing(
  [`Val` of an opaque type],
  read("../snippets/chapter-04/opaque/tests/shop/skus.bynk"),
  lang: "bynk",
)

#code-listing(
  [The run],
  read("../snippets/chapter-04/opaque-run.txt"),
)

The same thing reaches any record that holds a `Sku`: `Val[OrderLine]` is a
line whose sku is `"mock"`. The shop's `OrderId` is opaque too, so the
`Val[OrderId]` in its state-machine cases is `"mock"` as well. That is
harmless there, since any non-empty id will do and no case depends on which;
the id will change when #5223 is fixed, and nothing will notice. An `Order` driven directly won't notice, since its
handlers never check the sku again, but the value is one the shop's own
boundary would refuse, and a case that passed with it would be passing on a
value no request could carry.

Until #5223 is fixed, build the opaque value from its refined twin:
`skuFrom(Val[SkuCode])` is a valid `Sku` whose value the case doesn't care
about. The run above is the book's check on the bug. When it's fixed, the
failing case passes, the build notices, and the shop can take
`Val[OrderLine]` and `{ ...Val[OrderLine], qty: 1000 }` where it now writes the
line out.

== What it costs <ix-04-what-it-costs>

`Val` makes a case say less, and that is the point: what is left is what the
claim is about. The cost is that one value is all it proves. A case with
`Val[Quantity]` is a case about the quantity 1, and if the code is wrong only
for quantities over 999, no number of such cases will find it. That is what
properties are for.

A reader also has to know the table to know which value the case ran with.
Usually they don't need to, because the value doesn't matter. When it starts
to, for instance when a failure report shows `actual: 1`, the claim has
quietly come to depend on the fabricated value, and the case should write the
value it means.

And `Val` is only as good as the types. A type that says `String` accepts any
string, so `Val[String]` is refused rather than guess; a type that says what
it accepts gets a valid value for free. Most of the work of this chapter was
done in `shop.values`, by declaring what a sku, a quantity and an amount are.
The next chapter puts that same work to a second use.
