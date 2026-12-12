#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"
#let desk = "../snippets/returns-desk/"

= Time, latency and the platform <time-latency-and-the-platform>

A test that depends on the time of day passes in the morning and fails at
midnight. A test that waits for a timeout takes as long as the timeout. Bynk's
answer to both is that a case has its own clock, which only the case moves.
This chapter shows that clock, the stubs that take time on it, and the other
test doubles the platform gives a case for free.

== Fake timers in vitest <ix-09-fake-timers-in-vitest>

#lead-in[
The inventory's holds and the gateway's timeout, tested with vitest's fake
timers:
]

#code-listing(
  [Fake timers, in vitest],
  read("../snippets/chapter-09/conventional.test.ts"),
  lang: "typescript",
)

`vi.useFakeTimers` replaces `Date`, `setTimeout` and their relatives for the
whole process, and the test has to remember to put them back. Fake timers and
real I/O don't mix well: a promise waiting on a real socket never resolves
while the clock is frozen, and a test that advances by too little hangs until
vitest's own timeout fails it, with a message about the timeout rather than
the code.

== The harness clock <ix-09-the-harness-clock>

Each case has one clock. It starts at the epoch,
`Instant.fromEpochMillis(0)`, and it moves only when the case says so: by an
`advance`, or by waiting on a stub that takes time, as a later section shows. Under
test, the platform's `Clock` reads it, so `Clock.now()` in the inventory
returns whatever the case has advanced to.

#lead-in[
The shop's case for releasing old holds, with the clock moved between the two
reservations:
]

#code-listing(
  [Holds made at two times],
  source-between(
    read(shop + "tests/shop/inventory.bynk"), "case \"releaseStale returns the holds made before the cutoff, and only those\"",
  ),
  lang: "bynk",
)

The hold for `old` is made at one second, the hold for `new` at five, and the
cutoff is three. The case reads in the order things happen, and each
`advance` is in the same unit as the code it tests: a `Duration`.

#lead-in[
An `advance` takes nothing else. A bare number of milliseconds:
]

#code-listing(
  [An advance by a number],
  read("../snippets/chapter-09/advance-int/tests/shop/holds.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.test.advance_not_duration] Error: `advance Clock by` takes a `Duration`,
but this is `Int` \
Note: write a duration literal such as `15.minutes`
]

The clock only moves forward, and it is the same clock at every tier. At
`system`, where each context runs as its own Worker, the harness gives every
Worker the case's clock, so a case that advances at `unit` means the same
thing when it is moved to `system`.

== A clock that answers in turn <ix-09-a-clock-that-answers-in-turn>

`Clock.now` is an operation like any other, so it can be stubbed. Until
recently the shop's case above did that:
`stub Clock.now() returns each [Instant.fromEpochMillis(1000),
Instant.fromEpochMillis(5000)]`. The case passed, and it said less than it
seemed to.

A sequence stub answers calls in the order they are made. That case was right
only because `reserve` reads the clock once and `restock` doesn't read it at
all. Add a read anywhere before the second reservation, say a timestamp on a
restock, and every answer moves up one: the first hold gets the second hold's
time, and the case fails, though the code is right. The case was a claim about how many times the
inventory reads the clock, which chapter 8 counted among the claims that make
a refactor expensive. `advance` says when things happen, and leaves the
number of reads alone.

A `stub Clock.now` still has a place: where a case needs the clock to go
backwards, or to jump in an order no sequence of `advance`s can reach. Where
both apply, a stub wins over the harness clock for the operation it names.

== Scheduled time <ix-09-scheduled-time>

#lead-in[
A cron entry point is told when it was scheduled, and the case passes that
time in. The sweeper, run sixteen minutes after a hold was made:
]

#code-listing(
  [The sweeper at a scheduled time],
  source-between(
    read(shop + "tests/shop/inventory.bynk"), "case \"the sweeper releases a hold older than fifteen minutes\"",
  ),
  lang: "bynk",
)

The scheduled time isn't taken from the harness clock, because a cron
handler's time is the schedule's, not the moment the Worker happened to run.
The case states both: the hold is made at the epoch, the run is for 960,000
milliseconds later.

== Latency on the clock <ix-09-latency-on-the-clock>

The shop bounds its call to the processor with `within`:
`Processor.charge(reference, amount).within(chargeFor())`, where `chargeFor`
is ten seconds. A processor that takes longer is `Unavailable`, as one that
can't be reached is. Testing that needs a processor that takes time.

#lead-in[
A stub can take time on the case's clock, with `after`, or never finish, with
`never`. The shop's three cases:
]

#code-listing(
  [A processor that is slow, on time, and silent],
  source-between(
    read(shop + "tests/shop/payments.bynk"), "// The charge is bounded by `chargeFor`.",
    after: "case \"a processor that never answers is unavailable\"",
  ),
  lang: "bynk",
)

None of these cases waits. `within` puts its deadline on the case's clock,
and so does a stub with `after`. When a call hasn't finished and the only
calls still waiting are stubs, the harness moves the clock to the next timer.
A call into a real provider holds the clock back, so a case never times out
work that is simply doing I/O.

The second case is the boundary, and the rule for it is stated: a stub that
finishes exactly at the deadline wins. A processor that answers in ten
seconds is in time.

The first case also claims the log line, after `within` has given up. That is
an observation of a call the stub never finished, one provider down
(`Gateway`, under `CardProcessor`), and it holds.#footnote[
  Before Bynk 0.923.1 such an observation never finished, and the shop's case
  left the log line unclaimed (#5206).
]

#lead-in[
`after` takes a `Duration` too. A stub that says thirty and means seconds:
]

#code-listing(
  [A latency without a unit],
  read("../snippets/chapter-09/after-int/tests/shop/charges.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.stub.after_type] Error: `after` in a `stub` for `Gateway.authorise`
takes a `Duration`, such as `3.seconds`
]

A call is recorded when it is issued, so a call that `within` gave up on
still counts for `expect Gateway.authorise called once`. And the same stubs decide a `race`, where two effects are started and the first to finish
wins. The shop doesn't race anything, so this book has no case for it; the
Bynk Book's testing reference shows two mirrors raced with `after` stubs, and
the rule for a tie, which goes to the side issued first.#footnote[The Bynk
Book's testing reference, “Latency and virtual time — `after`, `never`”.]

== What the platform gives a case <ix-09-what-the-platform-gives-a-case>

`Clock` is one of the platform's capabilities. Each of the others has a test
double at `unit` and `integration`, which does no I/O and starts fresh for
each case. Most need no stub; a few fault until a case stubs them. These are the ones the shop and the returns desk
use:

#figure(
  block(width: 100%)[
    #set text(size: 8.7pt, hyphenate: false)
    #set par(justify: false, leading: 0.6em, first-line-indent: 0pt)
    #table(
      columns: (0.8fr, 3fr),
      inset: (x: 0.55em, y: 0.52em),
      stroke: (x, y) => if y == 0 { (bottom: 0.8pt + rgb("#4b44d6")) } else { none },
      table.header(
        text(weight: "semibold")[Capability],
        text(weight: "semibold")[Under test],
      ),
      [`Clock`], [The case's clock: the epoch, plus what the case has advanced.],
      [`Secrets`], [The suite's or case's `env` entry for the name, as a `Secret`, else `None`.],
      [`Logger`], [Records every call and prints nothing.],
      [`Events`], [Records every emit and delivers nothing.],
      [`Idempotency`], [In memory. A window lapses when the case advances the clock past it.],
      [`D1`], [A real SQLite database in memory, so statements run as they do on D1.],
      [`R2`], [An in-memory bucket for each instance.],
      [`Fetch`], [Faults on every call it isn't stubbed for: a test never reaches the network.],
    )
  ],
  caption: [Some of the platform's test doubles at #book-meta.bynk-version.],
)

Two of these are worth a closer look. The ledger's read model is a `D1`
database, and under test its statements run on real SQLite, so the shop's
cases test its SQL along with its logic. Where a case needs the database to
fail, it stubs the one operation: the ledger's failure cases stub
`Sales.run(_, _) returns Err(Failed("disk I/O error"))`, beside the cases
that let it succeed, in `tests/shop/ledger_events.bynk`.#footnote[
  Before Bynk 0.923.1 such a stub, in a suite whose helpers named another
  context's type, emitted TypeScript that didn't compile, so the shop kept
  these cases in a file of their own (#5205).
]

#lead-in[
And a double can be read back. The returns desk stores a customer's photo in
an `R2` bucket, and its case reads the bucket rather than observing the
`put`:
]

#code-listing(
  [Reading the bucket a case wrote to],
  source-between(
    read(desk + "tests/shop/returns.bynk"), "case \"a photo from the form is stored under its return\"",
    last: "\t}",
  ),
  lang: "bynk",
)

That is chapter 8's advice with the platform's help: the claim is about what
the code left behind, not about the call it made to leave it there.

The remaining doubles, including the others that fault until stubbed, such
as `Postgres` and Workers AI's `Ai`, are in the Bynk Book's testing
reference.#footnote[The Bynk Book's testing reference, “Platform capabilities
under test”.] A project can opt in to a real in-memory Postgres for its tests,
at a cost in start-up time.

== At `system` and beyond <ix-09-at-system-and-beyond>

At `system`, each context runs as a Worker, and a `stub` is refused: each
Worker builds its own providers. The harness clock still reaches every
Worker's `Clock`, so `advance` works, but `within` reads real time there. A
timeout is a `unit` case, where the stubs that take time are.

Against a deployment, with `bynk test --against`, the Workers read their own
clocks, which the runner can't move, so `advance` is refused. Chapter 14 runs
the shop's smoke suite that way.

== What it costs <ix-09-what-it-costs>

A clock the case controls is a clock the case has to move. A case that forgets
to advance tests the code at the epoch, and the epoch is a strange time: 1970,
a Thursday, at midnight. Code that does arithmetic on dates, such as "the end
of this month", deserves cases at the dates that matter to it, which means
advancing to them on purpose.

Latency on a stub is the latency you chose. It tests what the shop does when
the processor is slow, not whether ten seconds is the right deadline. That is
a question for production's metrics, which no test answers.
