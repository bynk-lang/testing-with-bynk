#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"

= Test data <test-data>

Every case starts from somewhere. Most of the book's cases have started from
nothing and built what they needed by calling the shop: restock, then reserve;
place, then cancel. That is the best start a case can have, because the state
it reaches is state the shop can reach. This chapter is about the cases that
can't start that way: a payload from outside, a record an older build wrote, rows
the shop would take a dozen calls to write, and a value too large to claim
field by field.

== Factories and fixtures in vitest <ix-10-factories-and-fixtures-in-vitest>

#lead-in[
The same needs, met the usual way in a TypeScript project:
]

#code-listing(
  [Test data, in vitest],
  read("../snippets/chapter-10/conventional.test.ts"),
  lang: "typescript",
)

Each piece is a convention the team keeps. The factory's defaults are
whatever its author chose, and a test that relies on one doesn't say so. The
`beforeEach` seed file is shared by every test in the file, so a test that
reads three rows may be reading two of its own and one from `seed.sql`. The
JSON fixture is read from a path at run time, and a typo in it is a failure at
run time. The old-format record is written through the store's own client,
straight into storage, so the test never sees the build's own load and upgrade
path read it. The snapshot
is written the first time the test runs outside CI, and that run passes, so a
snapshot that was never looked at can be committed with the code.

== Values in a case <ix-10-values-in-a-case>

A Bynk suite has no `beforeEach`. Each case starts with every agent empty and,
at `unit`, with its own in-memory D1 database with the migrations applied.
Nothing one case writes is there in the next, so a case's data is what the
case itself makes, in the order it makes it.

#lead-in[
The values a case needs are made by ordinary functions in the suite. The
ledger's suite has two:
]

#code-listing(
  [The ledger's helpers],
  source-between(
    read(shop + "tests/shop/ledger_events.bynk"), "fn placed(",
    nth: 2,
  ),
  lang: "bynk",
)

`placed` is a factory too, and it has defaults: every order is for
`WDG-0001`, placed by `alice`, and `envelope` fixes the publisher and the
time. Its parameters are the fields these cases vary, so each call says which
order, how many and at what price. A case that depends on a default, as the
ledger's sales case depends on the sku, should say so where it does. Chapter 4's `Val` covers the other fields, the
ones no case cares about: the record is valid, and the case says nothing
about its values. Between the two, a helper is for values a reader should
see, and `Val` for values a reader should not have to.

== A payload from a file <ix-10-a-payload-from-a-file>

A webhook from the payment processor arrives as JSON the shop didn't write. It
has fields the shop doesn't read, in an order the shop doesn't choose. A case
that builds the notice from the shop's own type tests the shop against
itself. The shop needs a case that reads one as the processor sends it.

#lead-in[
The notice, as the processor's documentation gives it:
]

#code-listing(
  [`fixtures/processor/payment-captured.json`],
  read(shop + "fixtures/processor/payment-captured.json"),
)

#lead-in[
A `fixture` declaration reads that file into a `String` constant for the
suite:
]

#code-listing(
  [A fixture, and the case that reads it],
  source-between(
    read(shop + "tests/shop/payments.bynk"), "// A notice as the processor sends it",
    last: "fixture",
  )
    + "\n\n"
    + source-between(
      read(shop + "tests/shop/payments.bynk"), "case \"a notice as the processor sends it is read and applied\"",
    ),
  lang: "bynk",
)

The path is checked when the suite compiles, so a fixture that names a file
that isn't there is `bynk.fixture.missing_file` at `bynk check`, not a failure
halfway through a run. The text is compiled into the test module, so the case
reads nothing from disk. A fixture is visible only to the suite that declares
it, and is never in a deployed Worker.

A fixture is the right home for anything someone else wrote: a webhook, a
partner's export, a page the shop scrapes. A value the shop writes itself is
better built in the case, where a change to its type reaches it.

== Records an older build wrote <ix-10-records-an-older-build-wrote>

The ledger's `Books` agent used to keep each total in a `Cell` of its own. It
now keeps one `Totals`, and a `migrate from 1` step carries a version 1 record
forward the first time an instance loads one. No call to today's `Books` can
write a version 1 record, so no case can reach one by driving the shop.

#lead-in[
`seed` writes an instance's stored record directly, before the case first
touches it:
]

#code-listing(
  [Books from the first build, and from a newer one],
  source-between(
    read(shop + "tests/shop/ledger_events.bynk"), "case \"books stored as three cells load as one total, and count on from it\"",
    after: "case \"books from a newer build fault on load rather than be guessed at\"",
  ),
  lang: "bynk",
)

The first seed is typed: `at 1` names the schema version, and the fields are
checked against the record `bynk.schema.lock` keeps for version 1, so a
misspelt or missing field is a compile error, not a surprise at load.#footnote[
  Before Bynk 0.923.1 a seed took only a raw JSON record, unchecked until the
  instance loaded it (#5157).
] The second can't be typed, since no build has written version 99, so it
writes the raw JSON a future build might, `__v` marker and all.

Either way the seed writes the record and stops. The instance's first call
loads it through the real path: the `__v` marker is read, the `migrate` step
runs, and the result is checked against the agent's type. So the first case
proves the step, and the second proves that a record from a build the code
has never seen faults rather than being read as something it isn't.

The same tool reaches states no handler can. Chapter 2's case for the
inventory's invariant used it without stopping on it: `reserve` guards
against negative stock, so no sequence of calls produces any, and the case
seeds `{"available":-5}` to show what the invariant does with data that a bad
migration or a hand edit has already broken.

#lead-in[
A seed has to come first. Seeding an instance the case has already called
is refused:
]

#code-listing(
  [A seed after a call],
  source-between(
    read("../snippets/chapter-10/refused/tests/shop/books.bynk"), "case",
  ),
  lang: "bynk",
)

#compiler-message[
[bynk.test.seed_after_use] Error: `Books("main")` has already served a call in
this case \
Note: a seed replaces the stored record under an instance that has loaded its
state; move the `seed` above the first use of the instance
]

The instance has loaded its record by then, so a seed would leave what it
holds and what is stored disagreeing. That is a state production never
reaches either.

== Rows in a database <ix-10-rows-in-a-database>

The ledger also keeps a read model: one row per order in a D1 table, `sales`,
so that `GET /sales/:sku` can answer what one sku has sold. At `unit`, the
ledger's cases fill it the way the shop does, by delivering `OrderPlaced` and
`OrderCancelled` events to the subscribers, and then ask the route.

At `system` the ledger runs as a Worker. A case there can't name the `Sales`
capability, because it is outside the Worker. It reaches the database through
two handles: `D1.peek`, which reads, and `D1.seed`, which writes.

#lead-in[
The ledger's system suite uses one of each:
]

#code-listing(
  [Peeking at the read model, and seeding it],
  source-between(
    read(shop + "tests/shop/ledger_system.bynk"), "case \"an order event reaches the read model through the ledger's queue\"",
    last: "\t}",
    nth: 2,
  ),
  lang: "bynk",
)

The first case delivers an order event and then reads what the ledger stored. The second
writes three rows directly, two for one sku and one for another, one of them
cancelled, and asks the route for a report over them. Placing and cancelling
three orders across two Workers would say the same thing in many more lines,
and most of them would be about orders, not reports.

A seed's SQL is checked like the shop's own: each statement is a literal,
prepared against the participant's migrations when the suite compiles.

#lead-in[
A seed that names a column the table doesn't have:
]

#code-listing(
  [A seed out of step with the migrations],
  source-between(
    read("../snippets/chapter-10/refused/tests/shop/ledger_system.bynk"), "let s <- seed.run(",
    last: "\t\t)",
  ),
  lang: "bynk",
)

#compiler-message[
[bynk.d1.sql_invalid] Error: the SQL of `D1.seed(shop.ledger.Sales).run`
doesn't prepare: table sales has no column named total \
Note: checked against the migrations of `shop-ledger-sales`, applied to an
empty in-memory SQLite
]

So when a migration renames a column, every seed that names it stops
compiling, the same as every query in the shop. A `seed.sql` file has no such
check: it fails when a test runs, and it fails in whichever test happens to run
first.

The two handles don't mix. A statement that would write through `D1.peek` is
`bynk.test.peek_write`, and a read through `D1.seed` is
`bynk.test.seed_read`. A seed statement is one `INSERT`, `UPDATE`, `DELETE`
or `REPLACE`, so a case can't change the schema behind the migrations' back.

A seed is the case's own claim about the world. It can write a row the shop
never would, such as a cancelled sale with no customer, and the case then
tests the report against data that can't happen. Seed what would be slow or
roundabout to reach, and keep each row one the shop could have written.

== A value too large to claim <ix-10-a-value-too-large-to-claim>

A placed order comes back as an `OrderView` of six fields. Most cases claim
the one or two fields they are about. Some values are the point of the case
as a whole, such as the body a route answers with, where a change to any
field is worth a look.

#lead-in[
`matches snapshot` claims the whole value:
]

#code-listing(
  [The placed order, as a snapshot],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "case \"a placed order reserves the stock, charges the total, then commits\"",
  ),
  lang: "bynk",
)

The value is encoded as `Json.encode` would encode it, and compared with the
copy stored for this case under this name, in
`snapshots/tests/shop/orders.snap.json`. That file is ordinary JSON with its
keys sorted, so it reads well in a review.

#lead-in[
Suppose `OrderView` gains a field, the order's total:
]

#code-listing(
  [`OrderView` gains a `total`],
  read("../snippets/chapter-10/view-total.diff"),
  lang: "diff",
)

#lead-in[
The snapshot no longer matches, and the failure shows how:
]

#code-listing(
  [The snapshot, out of date],
  source-between(
    read("../snippets/chapter-10/view-total.txt"), "  ✗ a placed order",
    last: "    at tests/shop/orders.bynk",
  ),
)

#lead-in[
`bynk test --update-snapshots` accepts the change, and the pull request
carries it as a diff of its own:
]

#code-listing(
  [The snapshot, updated],
  read("../snippets/chapter-10/view-total-snapshot.diff"),
  lang: "diff",
)

A snapshot that was never recorded fails too. Without `--update-snapshots`,
the run prints the value and says that no snapshot is recorded for the case,
so a CI run can't pass a snapshot nobody has looked at. Only the driver
writes the files, and only when asked.

The name of the case is part of the key. Renaming a case loses its snapshot:
the renamed case fails for want of one, and the old one is counted as
obsolete until `--update-snapshots` removes it.

Snapshots are for `unit` cases. In a `property` the value differs on every
draw, so a snapshot there is `bynk.test.snapshot_in_property`. At `system` and
in an integration suite it is `bynk.test.snapshot_needs_unit_suite`. A
value worth snapshotting there is usually produced by a function a unit case
can call.

== What it costs <ix-10-what-it-costs>

A seed skips the code that would have written the state. That is its purpose,
and it is also the risk: a seeded case is only as good as the seed, and nothing
checks that the shop could have got there. Prefer driving the shop where it is
cheap, and say in a comment why a case seeds when it does.

A snapshot is easy to accept. `--update-snapshots` updates every snapshot that
differs, the intended change and any accidental one together. The diff in the
pull request is the only review it gets, so a snapshot should be small enough
to read in a review. The orders snapshot of a placed `OrderView` is at the
small end: a reviewer reads it whole, and when a field is added, as in the
first section, the diff shows exactly that field. A snapshot of a hundred-line
value is a claim nobody reads.

A fixture goes stale when its sender changes. The processor's notice is a
copy of what it sent once. If it starts sending a field the shop needs, the
fixture won't show it until someone replaces the file with a new capture.
