#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"

= Tests in the pipeline <tests-in-the-pipeline>

Every run in this book so far has been someone at a terminal, reading the
output. A suite earns its keep in the runs nobody reads: on every push, on
every pull request, and against the system once it is deployed. This chapter
covers what changes when `bynk test` runs in a pipeline, and the four things
it adds for that: doc examples, machine-readable results, a smoke test of
every route, and runs against a real runtime.

== A pipeline in TypeScript <ix-14-a-pipeline-in-typescript>

A TypeScript Worker's pipeline is assembled. vitest runs the suites, with a
JUnit reporter for the CI system to read. A lint rule or a separate script
checks that the examples in the README still compile, if anyone has written
one. A smoke test is a list of `curl` commands or a Playwright script, kept in
step with the routes by hand. A run against a preview deployment needs its
own configuration, its own credentials and its own way of not tripping over
data left by the last run.

Each piece works. Each is also a second description of the system, which
drifts from the first unless someone keeps it in step. The pieces below are
`bynk test` flags, and they read the same project the suites do.

== Examples that are tests <ix-14-examples-that-are-tests>

A doc comment can carry an example in a fence marked `bynk test`.

#lead-in[
The shop's sku type, in `shop.values`:
]

#code-listing(
  [A documented example],
  source-between(read(shop + "src/shop/values.bynk"), "The text of a stock-keeping unit", last: "type SkuCode"),
  lang: "bynk",
)

`bynk test` runs each such fence as a case, named for its file and line, in
the suite of the unit it documents. The shop's runs in this book have listed
`doc example values.bynk:13` all along, without the book saying so. The
example is a claim like any other, and it fails like one.

#lead-in[
Allow a sku to have one to four digits, and forget the documentation:
]

#code-listing(
  [A pattern that outgrew its docs],
  read("../snippets/chapter-14/stale-doc.diff"),
  lang: "diff",
)

#code-listing(
  [The example, failing],
  read("../snippets/chapter-14/stale-doc.txt"),
  lang: "text",
)

The change came with its own case, that a one-digit sku is accepted, and it
passes. The failing line is the documentation's, not a test file's. The prose above
the fence still says four digits, and no tool checks prose, but the example
that showed it is now a failure in CI, which is usually enough to make someone
read the paragraph again. An example that can't go stale silently is worth
writing for
every type whose rules a reader has to know: the refinements, the parsers,
the commons functions other contexts call.

== Results a machine can read <ix-14-results-a-machine-can-read>

The rich output is for people. A pipeline wants something it can parse, and
`--format json` writes one JSON document for the whole run.

#lead-in[
The `shop.values` suite, alone, with `--suite shop.values`:
]

#code-listing(
  [`bynk test --format json`],
  read("../snippets/chapter-14/doc-examples.json"),
  lang: "json",
)

Each case carries its outcome and its tier, and a doc example says where it
came from with `origin: "doc"`. A failing case carries its failure as well,
and a `--coverage` run adds a `coverage` block. The exit code
is the gate: zero when every case passed, non-zero otherwise. `--format
ndjson` writes the same results as one event per line, as each suite finishes,
for a dashboard that wants them during the run.

The shop's CI doesn't read the JSON itself. It uses Bynk's GitHub Action,
which runs the format check, the type check and `bynk test`, and turns each
diagnostic into an annotation on the pull request's diff. The same document
feeds the Testing view in VS Code, below.

== Every route, once: `--smoke` <ix-14-every-route-once>

`bynk test --smoke` runs no suite of yours. It writes a `system` suite for
each `from http` service and runs that. Every route is called with arguments
`Val` fabricates, from chapter 4, and must answer without a `5xx` and with a
body that decodes as its declared type. A route with a JSON body must refuse
a malformed one, and a route behind an actor must refuse a call with no
credential. A route `Val` can't fill is skipped and named, which is one more
reason to give a refined type an `@example`.

It is a floor, not a test. It knows nothing about what a route should answer,
only that it answers. Its value is that it covers a route the day the route is
written, before anyone has thought about its cases, and that it keeps up with
the routes without being edited. `--smoke --print` prints the suites instead
of running them, as a start for a real suite.

On the shop the smoke writes eighteen cases for eight routes, and they pass.
The shop's CI runs it as a gate.#footnote[
  Before Bynk 0.923.1 the suite the smoke wrote for the ledger didn't check,
  and it wrote none for the orders context (#5204), so the shop's CI ran the
  step with `continue-on-error` and a comment naming the issue, to be found
  and taken off by whoever moved the pin. Before Bynk 0.940.0 it also passed
  the wrong type of headers to the returns desk's streamed photo route
  (#5272).
] On the returns desk, at #book-meta.bynk-version, two of its cases fail
with a `TypeError` on the `@multipart` photo route: the `File` that `Val`
fabricates for the form has no bytes to send (#5437). A failing smoke case
is either a bug in the route or one in the smoke, and this one is the
smoke's.

== Against a running system <ix-14-against-a-running-system>

A `system` suite runs the Workers in process, with the platform's doubles. It
can't show what only the real runtime does. `bynk test --against dev` sends
the same `system` cases to a `bynk dev` the runner starts for the run, and
stops it afterwards. That is the real runtime, workerd, and the real Worker
entry points, but `wrangler dev`'s local simulations of Durable Object
storage, KV, D1 and queues, not Cloudflare's own. A deployment named under
`[test.targets]` in `bynk.toml` is the step that reaches real bindings:
`--against preview` runs the cases against it, with its secrets read from the
environment. `--against` never takes a bare URL, and refuses a
target marked `production = true`.

A real runtime keeps state. The in-process tier starts each case empty; a
deployment remembers every order every earlier run placed. A case that will
run against one has to be written for that.

#lead-in[
The shop's cross-Worker case, rewritten for it:
]

#code-listing(
  [A case that holds on a real system],
  source-between(
    read(shop + "tests/shop/orders_system.bynk"),
    "// Against a deployment, state persists between runs",
    last: "\t}",
  ),
  lang: "bynk",
)

`run.id` is new for each `--against` run and `"local"` in process, so the
order id is one no earlier run used. An interpolated string isn't a literal,
so it is checked as a `Label` before it becomes an order id. The stock is checked against what the
restock returned rather than a fixed level, because the deployment's stock is
whatever the last run left. That still assumes one run against the target at
a time. Two pull requests running `--against preview` together restock the
same sku, and one's order can land between the other's restock and its read,
so a pipeline serialises its runs per target. And a read that comes too soon
after a write is retried: a failing `expect` re-runs the safe requests before it until it
holds or `--settle` runs out, five seconds by default, and the report counts
the retries.

Some cases can't run remotely at all. A deployment answers only on its public
routes, so a case that calls an `on call` service, as the payments `system`
cases call `shop.payments.authorise`, is refused before anything runs. The
error names the case and the service, and says to drive it through an `http`
route instead.

A case that moves the clock, seeds a database, delivers a queue message or
runs a cron handler is refused the same way. `--skip-unsupported` skips each
one instead and names it, so the run says what it didn't test.

Against `dev`, the shop's three cases that use only public routes run and
pass, and `--skip-unsupported` names the six it skipped. The returns desk's
seven customer cases pass too, its `303`s included, and its three staff
cases are refused before anything runs: they sign in through `Oidc`, and a
run against a target can't mint a token the identity provider would
sign.#footnote[
  Before Bynk 0.940.0 the shop's `system` suites didn't type-check against
  `dev`, because a helper the remote run added had the same name as one the
  in-process run already had (#5270); the remote driver followed a `303` and
  reported the page at the other end (#5267); and an `Oidc` case failed at
  run time with a message about an in-process Worker rather than being
  refused as unsupported (#5271).
] So the remote run tests less than the in-process one, as it should: it is
the check that the real runtime agrees, not a second copy of the suite.

== When a case needs a debugger <ix-14-when-a-case-needs-a-debugger>

A failure report, a `trace` (chapter 8) and the observations usually say
enough. When they don't, `bynk test --inspect` builds the tests for
debugging and starts the runner under Node's inspector, paused, and prints
the URL to attach to. Breakpoints set in a `.bynk` file hold, because the
emitted code carries source maps back to it. Combine it with `--case` to stop
in one case rather than the whole run.

The Bynk extension for VS Code puts the same runner behind the editor's
Testing view. It discovers the suites and cases with `--no-run --format json`,
runs one case from the `▷` beside it, and runs with coverage into the
editor's coverage view. Doc examples appear as
cases with a `doc` tag, so they can be filtered together.

== What it costs <ix-14-what-it-costs>

The in-process suites are the gate, and they cost what chapter 12 said. The
additions here cost little each. A doc example is a case. `--format json` is
the same run. The smoke is one more `system` run, over every route. A remote
run is slower than the in-process one, because each request crosses a real
network and a real runtime, and it needs a deployment to point at and the
secrets to call it.

What they buy is drift that can't happen: examples that fail when the code
moves, a smoke that follows the routes, and cases that run unchanged in
process and against a deployment. What they can't buy is judgement. A
deployment that passes every case is one that does what the cases say.
The epilogue is about what that leaves for a person to decide.
