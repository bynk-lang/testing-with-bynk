#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"

= Observation without spies <observation-without-spies>

Most claims in this book are about values: what a call returned, or what an
agent holds afterwards. Some requirements are about what the code did to
something else. A declined card must give the stock back. An order that is out
of stock must not charge the card. Neither shows up in the order's own result,
so a case has to look at the calls. This chapter is about how it does, and
about which calls are worth a claim.

== Spies in vitest <ix-08-spies-in-vitest>

#lead-in[
The order handler, tested with hand-made spies:
]

#code-listing(
  [Spies, in vitest],
  read("../snippets/chapter-08/conventional.test.ts"),
  lang: "typescript",
)

The handler takes its collaborators as arguments so the test can hand it
spies, and a `beforeEach` clears what they recorded. The order of the calls
comes from `mock.invocationCallOrder`, a counter shared by every mock in the
process, compared by hand. None of this is checked against the real services:
`stock.reserve` is whatever object the test built.

== Recorded at the seam <ix-08-recorded-at-the-seam>

In a test build, every call through a seam is recorded: a capability's
operation, and a consumed context's service once it is stubbed. A case reads
the record with an `expect`. There is nothing to set up and nothing to clear,
since each case starts with an empty record.

#lead-in[
The shop's case for an order that goes through:
]

#code-listing(
  [A placed order, observed],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "case \"a placed order reserves the stock, charges the total, then commits\"",
  ),
  lang: "bynk",
)

The subject of each claim is an operation, named and not called: `Pay.authorise`,
not `Pay.authorise(…)`. The forms are few:

- `called`, `never called`, `called once` and `called 3 times` count the calls.
- `called once with amount == 7500` counts the calls that match a predicate,
  in which the operation's parameters are in scope by their declared names.
- `A.op before B.op` holds when both were called, and the first call to `A.op`
  was issued before the first call to `B.op`.

`Events.emit[OrderPlaced]` is a generic operation, observed at one type
argument: an `OrderCancelled` emitted by mistake wouldn't count towards it.

A `with` predicate is the same predicate surface as every `expect`. It must
be pure, since it is checked against every recorded call, and a call inside it
is refused rather than run once for each.

#lead-in[
Only a seam of the unit under test can be observed. The payments context
reaches the network through the gateway adapter, so it can't claim that a
charge made no request:
]

#code-listing(
  [An observation of another unit's seam],
  read("../snippets/chapter-08/not-consumed/tests/shop/charges.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.observe.not_a_seam] Error: `Fetch` is not a capability the unit under
test consumes; only a consumed capability's calls can be observed
]

The shop's own version of that case claims `Gateway.authorise never called`,
which is the payments context's seam and says the same thing one level up.

== What a failure says <ix-08-what-a-failure-says>

#lead-in[
A copy of the shop whose order handler charges the line's unit price instead
of the order's total, and forgets to give the stock back when a card is
declined:
]

#code-listing(
  [Two bugs in the order handler],
  read("../snippets/chapter-08/broken.diff"),
  lang: "diff",
)

#lead-in[
Against it, the four of the shop's cases that the bug breaks, copied into one
file (the first without its snapshot line, since a snapshot belongs to its
file):
]

#code-listing(
  [The run],
  read("../snippets/chapter-08/broken.txt"),
)

Each failure names the claim and the line. It doesn't say what was recorded
instead: whether `Pay.authorise` was called with the wrong amount, called
twice, or not called at all. vitest's `toHaveBeenCalledWith` prints every call
it received, and at #book-meta.bynk-version Bynk's report doesn't
(#5255). Until it does, the quickest way to see the calls is to bind
them.

== The calls as a value <ix-08-the-calls-as-a-value>

`trace(Pay.authorise)` is the record itself: a `List` with one entry for each
call, in the order they were made, and each entry a record of the call's
arguments by parameter name. It is asserted on with the ordinary `List`
operations, so there is no special syntax for "every call" or "some call".

#code-listing(
  [Two orders, two charges],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "case \"each order is charged its own total\"",
  ),
  lang: "bynk",
)

The case uses `any` for each charge rather than a claim about the first
entry and then the second. The requirement is that each order is charged its own total, not that the two
charges happen in a particular order, so the claim doesn't fix one. A
parameter whose type is `Secret` or `Authorization` is left out of the
record, so a trace can't leak one into a failure report.

#lead-in[
`trace` is also the way round the gap above. Add `expect trace(Pay.authorise)
== []` to the failing case, run it against the broken copy, and the report
prints the calls as its `actual` side:
]

#code-listing(
  [The calls, printed],
  read("../snippets/chapter-08/traced.txt"),
)

One call, for 2,500 where the order came to 7,500. Take the line out again
once it has told you that.

== Issue order <ix-08-issue-order>

`before` compares the order in which calls were issued, not the order in
which they finished. In the handler above that is the same thing, since each
call is awaited before the next begins. In a `par` block it isn't: the first
call of each branch is issued in source order, and later calls follow
whichever branch finishes first. A claim about which of two concurrent effects
finished first is a claim about a race, and chapter 9 shows how a stub's
latency decides one.

== Which calls deserve a claim <ix-08-which-calls-deserve-a-claim>

Every observation in the shop's suites is one of three kinds.

The first is an effect on something outside the code under test that the
requirement names. A declined card releases the stock, an order out of stock
is never charged, an order is charged its total, once. These are the claims
the chapter opened with, and the customer would notice each one failing: a
product that shows as sold out though nobody bought it, or a charge for an
order that was refused.

The second is an order the requirement names. `Stock.reserve before
Pay.authorise` is there because charging a card for stock that might not be
there is the bug the order handler exists to prevent. If the requirement said
only "reserve, charge and commit", the claim would be about the code's
structure rather than the shop's behaviour.

The third is a log line. A log is output too, with operators as its readers,
and the shop logs on purpose where a failure would otherwise be silent:
`CardProcessor`'s doc comment explains that failing closed is "quiet from
outside, a `503` and nothing more, so it is logged".

#lead-in[
The trouble with the third kind shows up in a refactor. A copy of the shop
moves the "unavailable" log out of `CardProcessor` and into the `authorise`
service, so that both ways of being unavailable are logged in one place, in
one format:
]

#code-listing(
  [The log, moved],
  read("../snippets/chapter-08/moved-log.diff"),
  lang: "diff",
)

#code-listing(
  [The shop's case, against the refactor],
  read("../snippets/chapter-08/moved-log.txt"),
)

The customer sees no difference, and the shop's case fails. Whether it should
is a question about the requirement, not about Bynk. If an alert matches on
the text, the text is part of what the shop promises its operators, and the
case is right to fail: the refactor needs the alert changed with it. If no one
matches on the text, the case has claimed more than the requirement, and
`expect Logger.error called once` says all that it needs to.

Claims that don't fit any of the three kinds are the ones that make a
refactor expensive. The usual one is a claim about a query: how many times
the code read the stock level, or a secret, or the clock. A read changes
nothing outside the code, so the requirement doesn't care how often it
happens, and the case should claim what the code did with the answer instead.
A stub supplies the answer, the result shows what was done with it, and the
number of reads stays free to change.

== What it costs <ix-08-what-it-costs>

An observation is a claim about one case. It says that this order, placed
this way, charged once. It doesn't say that every path through the shop that
takes money also records a payment. That is a rule about the code, and the
places for rules are the ones chapter 3 sorted: a contract, an invariant, or
a type.

It also ties a case to the seams. A case that observes `Pay.authorise` breaks
if the orders context stops calling payments directly, even if the customer
sees the same thing. That is the price of stating the first two kinds of
requirement at all, and it is worth paying for them and for nothing else.
