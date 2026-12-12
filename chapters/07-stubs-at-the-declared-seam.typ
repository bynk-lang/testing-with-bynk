#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"

= Stubs at the declared seam <stubs-at-the-declared-seam>

Chapter 2 used two stubs without stopping on them: a gateway that faults and an
order agent that is busy. This chapter takes stubs in full: where one can go,
what it can say, why it can't hold any logic, and what to do when a test seems
to need some.

== Mocks in vitest <ix-07-mocks-in-vitest>

#lead-in[
The payments service as a TypeScript project might test it, with the module
that talks to the processor mocked out:
]

#code-listing(
  [Mocking a module, in vitest],
  read("../snippets/chapter-07/conventional.test.ts"),
  lang: "typescript",
)

`vi.mock` replaces a module by its path. The test file and the code under test
have to agree on that path, and nothing says the code under test reaches the
processor only through that module: a second import, or a direct `fetch`,
goes past the mock to the network. The replacement starts out returning
`undefined`, which is not a value the real module could return, so a test that
forgets to set it up fails somewhere downstream with a message about
`undefined`. And the `FakeGateway` at the top, written for the tests that want
something closer to the real thing, is a second implementation of the
processor, with its own rules, its own memory of which references it has
seen, and no tests of its own.

== The seam <ix-07-the-seam>

In the shop, the payments context reaches the processor through one
capability, `Gateway`. The context `consumes` it from the `shop.gateway`
adapter, and the provider that charges a card declares that it needs it with
`given`:

#code-listing(
  [The provider that charges a card],
  source-between(
    read(shop + "src/shop/payments.bynk"), "provides Processor = CardProcessor given Gateway, Logger, Secrets {",
  ),
  lang: "bynk",
)

`consumes` declares the seam, `given` requires it, and a `stub` substitutes it
under test. The seam is declared in the source, so a test doesn't have to find
it by path, and nothing in `CardProcessor` can reach the processor without
going through it: it has no `Fetch`.

#lead-in[
A case from the shop's payments suite, with `Gateway` stubbed:
]

#code-listing(
  [A charge through a stubbed gateway],
  source-between(
    read(shop + "tests/shop/payments.bynk"), "case \"without the fake, a charge goes to the gateway with the order as its reference\"",
  ),
  lang: "bynk",
)

`stub Gateway.authorise(_, _) returns Ok("auth_123")` answers every call to
`authorise`, whatever its arguments, with that value. The last line is an
observation, which chapter 8 takes up. A stub doesn't need one: it supplies an
answer and claims nothing.

== What a stub can say <ix-07-what-a-stub-can-say>

The left of a stub is a call pattern: the capability, the operation, and one
pattern for each argument. A pattern is `_` for any value, or a literal the
argument must equal. The right says how the call ends:

- `returns v`: the call returns `v`.
- `fails`: the call faults, as a real provider's would on a bug or a broken
  connection.
- `returns each [a, b, …]`: successive calls get successive answers.
- `returns v after d` and `never`: the call takes time, or never ends.
  Chapter 9 takes these up.

An `Err` is a value, not a fault. A processor that declines a card answers
`Err(GatewayError.Declined)`, so its stub `returns` that, and the case claims
it with `is`. `fails` is for what isn't an answer at all.

The value on the right is checked against the operation's declared type. A
stub that returns the id without the `Ok` around it:

#code-listing(
  [A stub of the wrong type],
  read("../snippets/chapter-07/rhs-type/tests/shop/charges.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.stub.rhs_type] Error: the value provided for `Gateway.authorise` does
not match the operation's declared return type `Effect[Result[String, GatewayError]]`
]

That check is what keeps a stub in step with the seam. If `Gateway.authorise`
changes what it returns, every stub of it stops compiling. A
`mockResolvedValue` is typed against the real module too, but vitest strips
types without checking them: the mock goes stale unless the project also runs
`tsc` over its tests, and a cast gets past even that. A stub's check is part
of compiling the suite, and there is no cast to write.

#lead-in[
Stubs for the same operation are tried top to bottom, and the first that
matches answers. A stub in a case comes before one in the suite. The orders
suite stubs both of the contexts it calls, for every case in the file, as a
sold-through order would find them:
]

#code-listing(
  [Suite-scoped stubs],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "// The other contexts, stubbed for every case in this file",
    last: "stub Pay.authorise",
  ),
  lang: "bynk",
)

A case that needs another answer stubs that one operation again, and every
other operation keeps the suite's answer. The case "out of stock is a 409, and
no card is charged" adds only `stub Stock.reserve(_, _, _) returns
Err(Insufficient)`. Read the case and you see the one thing that differs from
the happy path.

== Why a stub has no body <ix-07-why-a-stub-has-no-body>

#lead-in[
A stub is a value or a fault. It can't compute its answer from the arguments,
as `FakeGateway` does:
]

#code-listing(
  [A stub with logic],
  read("../snippets/chapter-07/stub-body/tests/shop/charges.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.parse.expected_token] Error: expected identifier `returns`, `fails`,
`never`, `rejected`, `faulted` or `unreachable` after the `stub` call pattern,
found `{`
]

There is no syntax for it, on purpose. A double that needs logic is a second
implementation of the thing it stands in for, and its logic has to be tested
too. When a case seems to need one, there are two better places for the
logic. If the rule is the shop's, such as "a charge over 1,000.00 is
declined", it belongs in the shop's code, where `fakeCharge` has it, with a
contract the runner attacks (chapter 6). If the rule is the processor's, such
as "a `402` means declined", it belongs in the real binding, tested one seam
further down. The next section does that.

Where a case needs different answers to different arguments, patterns say so
without a body: `stub Gateway.authorise("o1", _) returns
Err(GatewayError.Declined)` above `stub Gateway.authorise(_, _) returns
Ok("auth_1")`.

#lead-in[
A stub is also fixed for the whole case. It is a declaration about the case,
not a step in it, so it can't be changed halfway through:
]

#code-listing(
  [A stub after a statement],
  read("../snippets/chapter-07/stub-late/tests/shop/charges.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.parse.clause_after_statement] Error: `stub` clauses must come before a
case's statements
]

#lead-in[
The case wants the gateway to be unavailable and then succeed. That is a sequence, and
`returns each` says it in one clause. The shop's version:
]

#code-listing(
  [A sequence of answers],
  source-between(
    read(shop + "tests/shop/payments.bynk"), "case \"a second attempt at an order sends the same reference, so it cannot charge twice\"",
  ),
  lang: "bynk",
)

Each call takes the next answer, and once the list runs out, the last answer
repeats. An entry can be `fails`, so `[fails, fails, Ok("auth_2")]` is a
processor that faults twice and then recovers.

== One seam further down <ix-07-one-seam-further-down>

The payments suite stubs `Gateway`, so none of its cases runs the adapter's
binding: the TypeScript in `gateway.binding.ts` that builds the HTTP request
and reads the processor's answer. That binding makes the decisions a
`FakeGateway` would otherwise copy, such as which statuses mean declined and
what to do with a body it can't read.

#lead-in[
The adapter has seams of its own. Its provider is `given Fetch, Secrets`, so a
suite on the adapter can stub `Fetch` and run the real binding:
]

#code-listing(
  [The gateway's binding, with `Fetch` stubbed],
  source-between(
    read(shop + "tests/shop/gateway.bynk"), "suite shop.gateway",
    after: "case \"a 402 is a declined card\"",
  ),
  lang: "bynk",
)

The suite claims results, and whether the binding called `Fetch` at all:
with no key it never does, and an authorisation is one call.#footnote[
  Before Bynk 0.923.1, observing a capability in an adapter's suite emitted
  TypeScript that didn't compile (#5254).
] What the request holds, its URL, its credentials and its idempotency key,
is checked by the shop's binding tests, which test the TypeScript as
TypeScript. `Secrets` needs no stub: under test it reads the case's `env`
block, so the first case, with no `env`, has no API key. `answer` is an ordinary function
in the suite, which keeps the stubs short. A stub can't compute, but the value
on its right can call a function.

The two suites divide the work. The payments suite decides what the shop does
with each outcome, at the seam it declared. The gateway's suite decides which
outcome each of the processor's answers is, at the seam its binding declared.
Neither stub carries a rule.

#lead-in[
The adapter's seam can also be stubbed from further up. A case in the
payments suite can stub `Fetch` for the binding to find, as long as the
suite is at `integration`, where the real adapter runs; at `unit` there is no
`Gateway` provider at all:
]

#code-listing(
  [`Fetch` stubbed from the payments suite],
  read("../snippets/chapter-07/unstubbed/tests/shop/wire.bynk"),
  lang: "bynk",
)

The run is in the next section's transcript, and the case passes: the
checker accepts the stub because `Fetch` is reachable through a consumed
context, and the harness hands it on to the binding.#footnote[
  Before Bynk 0.923.1 the checker accepted this stub, but it never reached the
  binding, and an adapter capability that no case in the suite stubbed
  crashed with a `TypeError` (#5253).
] It is still usually the wrong place. A case like this one claims two
things at once, what the binding makes of a `402` and what payments makes of
a decline, and each already has its own suite at its own seam. Stub a seam
from the suite of the code that declares it, and reach further only for a
case about the two together.

== When nothing is stubbed <ix-07-when-nothing-is-stubbed>

A seam with no stub gets the tier's default. For the platform's capabilities,
such as `Clock`, `Logger` and `Secrets`, that is a test double, which chapter
9 describes. `Fetch` has none: a test never reaches the network, and a call
that isn't stubbed faults. An adapter's capability, such as `Gateway`, has no
provider at all at `unit`.

#lead-in[
Two cases, one with `Gateway` stubbed and one without:
]

#code-listing(
  [A case with nothing stubbed],
  read("../snippets/chapter-07/unstubbed/tests/shop/charges.bynk"),
  lang: "bynk",
)

#code-listing(
  [The run],
  read("../snippets/chapter-07/unstubbed.txt"),
)

The case faults, and the fault names the operation. Compare the `undefined`
a forgotten `mockResolvedValue` returns.

== Services and agents <ix-07-services-and-agents>

A context the unit consumes is a seam for its services. The orders suite's
`stub Pay.authorise(_, _) returns Ok("auth_1")` answers the payments
context's `authorise` service, so the orders `api` can be tested without
running payments at all. The right side is typed against the service's
declared result, as a capability's is. A service has more ways to end than a
capability, because the call crosses a Worker boundary: it can be refused
(`rejected NotAdmitted`), fault (`faulted`), or not be reached
(`unreachable`), and a stub can say each of these.

#lead-in[
A case that reaches another context's service without a stub for it is
refused. This one stubs the inventory and not payments:
]

#code-listing(
  [A service left unstubbed],
  read("../snippets/chapter-07/unstubbed-service/tests/shop/placing.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.tier.cross_context_needs_system] Error: case `"out of stock is a 409"`
calls `api`, which calls `shop.payments.authorise` in another context, but it
is a `unit`-tier case
]

An order that is out of stock never reaches payments, so at run time the
missing stub wouldn't matter. The check doesn't follow the run: it looks at
every service `api` can call. Below `system` a call to another context is
either stubbed or refused, and a real one needs the `system` tier, where each
context runs as its own Worker. A case can't make a real cross-context call
in-process by accident, and it can't depend on a path not being taken.

An agent is not a seam in the same way. Its state and its invariants are what
the case is testing, so it is never given an answer it didn't compute.
Chapter 2's `stub Order.open(_, _) unreachable` makes an agent busy, and
`faulted` makes it fault: those are the two outcomes that come from the
platform rather than from the agent's code.

#lead-in[
A stub that returns a value from an agent:
]

#code-listing(
  [An agent's answer, stubbed],
  read("../snippets/chapter-07/agent-returns/tests/shop/payments.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.stub.agent_stub] Error: `stub Payment.view` can end only in `faulted` or
`unreachable`, not `returns` \
Note: a stubbed value would bypass the agent's state and invariants: test
those through the real agent
]

To see a captured payment, capture one. The shop's case "a notice delivered
twice is applied once" drives `Payment` through its webhook notices and reads
the status it ends with.

== What it costs <ix-07-what-it-costs>

A stub is an answer you chose. The compiler keeps its type in step with the
seam, but not its meaning: if the processor starts answering `409` for a card
it has seen before, every stub of `Gateway` still returns what it always did.
The gateway's suite narrows that gap, since it tests the binding against the
answers the processor documents. What the processor actually does is a
question for the `system` tier and the end-to-end scenarios, where nothing
is stubbed and a real request goes out. Chapter 12 goes there.

The rule that a stub has no body costs some typing. A case that wants a
processor with memory, one that remembers which references it has seen,
can't have one. It gets a sequence of answers, which says what the case
expects to happen, and the memory stays in the code that has to have it.
