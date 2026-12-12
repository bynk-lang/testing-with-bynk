#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"
#let desk = "../snippets/returns-desk/"

= Every way in <every-way-in>

A request reaches the shop through a router, an auth seam, and a decoder
before any handler runs. A queue message is serialised and parsed on the way.
A cron run arrives with a time and nothing else. Most of the book's cases have
called handlers directly, with the caller given and the value already typed.
This chapter goes in the way production does: through the `system` tier, one
entry point at a time, including the requests the shop has to refuse.

The shop has no browser-facing routes, so this chapter also uses the returns
desk, the book's companion project: customers file returns with a form and a
photo, and staff decide them on a live desk.

== Requests in vitest <ix-12-requests-in-vitest>

#lead-in[
Testing the shop's entry points in a TypeScript project, with Cloudflare's
Workers pool for vitest:
]

#code-listing(
  [Entry points, in vitest],
  read("../snippets/chapter-12/conventional.test.ts"),
  lang: "typescript",
)

`SELF.fetch` does go through the Worker's real `fetch`, which is the right
idea. Everything around it is the test's to build. The credentials are signed
by helpers that reimplement the issuers, so a test passes against the
helper's idea of a valid token. To reach the parser, the test that sends a
body that isn't JSON has to sign it first with the same helper. And the queue
and cron handlers aren't behind `fetch` at all: the queue test builds a batch
with the pool's helpers, calls the handler itself, and reads the Durable
Object over RPC to see what happened. Each entry point brings its own harness.

== The `system` tier <ix-12-the-system-tier>

A `suite … as system` stands each context up as the Worker it deploys as, in
process, with the bindings between them. A case drives a service by the same
address it uses at `unit`, `api.GET(…)` or `deliveries.message(…)`, but the
call now goes through the Worker's real entry point: the router and the
auth seam for a route, the queue consumer's batch for a message, the
`scheduled` handler for a cron run.

It is the slowest tier, and the only one that tests the boundary. Each section
below is something only it can test.

== The boundary, refusing <ix-12-the-boundary-refusing>

A typed argument is valid by construction. A `ReturnForm` built in a case
already has a non-empty sku and a reason under 500 characters, so a case that
sends one can only test the handler. To test the decoder, a case has to send
what a browser sends.

#lead-in[
`Wire` passes a raw string to the boundary, unvalidated:
]

#code-listing(
  [The returns form, as a browser sends it],
  source-between(
    read(desk + "tests/shop/returns_system.bynk"), "case \"the form a browser sends is decoded at the boundary\"",
    last: "\t}",
  ),
  lang: "bynk",
)

A call with a `Wire` argument, or one made `by` a failure principal (the
checklist below), answers with an `HttpOutcome` rather than the handler's own
result. `Rejected` carries why the boundary refused the request
before any handler ran: a refinement it broke, JSON or a form that didn't
parse, a media type the route doesn't take, a body too large, a missing or
bad credential. `Handled` carries the handler's result, so `Handled(SeeOther(_))`
says the request got through and the handler redirected.

The desk's other two uploads are refused the same way. A photo posted to the
multipart route as plain text is `Rejected(MalformedForm(_))`, and a streamed
photo sent as text to a route that takes images is
`Rejected(UnsupportedMediaType(_))`. The case states which boundary refused
it, which the vitest test couldn't.

== Forms, cookies and origins <ix-12-forms-cookies-and-origins>

A customer reaches the desk from the shop, signed in with the shop's bearer
token, and the desk swaps it for a session cookie the browser keeps.

#lead-in[
The swap, and the cookie it sets:
]

#code-listing(
  [A session cookie for a bearer token],
  source-between(
    read(desk + "tests/shop/returns_system.bynk"), "case \"a customer swaps their shop token for a session cookie\"",
    last: "\t}",
  ),
  lang: "bynk",
)

`by Shopper("alice")` sends a real bearer token for `alice`, signed with the
suite's test secret, and the Worker's seam verifies it. `r.cookies()` reads
the `Set-Cookie` headers the response carried. Later cases sign in
`by Customer("alice")`, and the driver sends a session cookie the desk's own
seam verifies.

#lead-in[
A form that changes something should be refused when it is posted from
another site. Browsers say where a request came from, and the case sends
those headers:
]

#code-listing(
  [A form from another site],
  source-between(
    read(desk + "tests/shop/returns_system.bynk"), "case \"a form posted from another site is refused, and the same form from this site is not\"",
    last: "\t}",
  ),
  lang: "bynk",
)

The case sends the form twice, once from each origin and for different
orders, so a refusal for some other reason can't pass it.

== The auth seam, as a checklist <ix-12-the-auth-seam-as-a-checklist>

An actor's seam has to refuse every credential that isn't valid. At `system`,
Bynk provides a principal for each way a credential can be bad, and the
driver builds that credential for the route's scheme:

#figure(
  table(
    columns: (auto, 1fr),
    align: (left, left),
    stroke: none,
    table.hline(),
    [*Principal*], [*What the driver sends*],
    table.hline(),
    [`Nobody`], [no credential at all],
    [`Forged`], [a well-formed credential signed with a key the seam doesn't hold],
    [`Expired`], [a valid token or cookie whose lifetime ended an hour ago],
    [`Stale`], [a valid signature, timestamped past the actor's tolerance],
    [`WrongIssuer`, `WrongAudience`], [a valid token for another issuer or audience],
    [`WrongAlgorithm`], [a token with `alg: none`, and one signed with the public key as an HMAC secret],
    [`NoSubject`], [a valid token whose subject is empty, and one with none],
    [`Revoked`], [a valid cookie or API key that was revoked],
    [`Malformed`, `Unknown`], [an API key with a bad checksum, and keys never issued],
    table.hline(),
  ),
  caption: [The failure principals, at #book-meta.bynk-version.],
)

Which principals apply follows from the actor's scheme. The shop's
customer routes take a bearer token, so `Nobody`, `Forged` and `Expired`
apply. The processor's webhook is an HMAC signature with a timestamp, so
`Nobody`, `Forged` and `Stale` apply.

#lead-in[
Each is a case:
]

#code-listing(
  [The shop's two seams],
  source-between(
    read(shop + "tests/shop/orders_system.bynk"), "case \"a customer's route refuses no token, a forged one and an expired one\"",
    last: "\t}",
  )
    + "\n\n"
    + source-between(
      read(shop + "tests/shop/payments_system.bynk"), "case \"an unsigned, forged or stale notice is refused at the boundary\"",
      last: "\t}",
    ),
  lang: "bynk",
)

The staff desk's identity provider has the longest list. Its case drives the
six principals an `Oidc` seam must refuse, including the two algorithm
attacks that real JWT libraries have shipped bugs for. The vitest equivalent
would need a test that forges each of those tokens itself.

A principal is checked against the route. `by Expired` on the webhook is
refused, because a signature has no lifetime and the right principal is
`Stale`. Each principal, and `Wire`, is refused below `system`, where there is
no seam and no wire.

#lead-in[
Three such mistakes, in one project:
]

#code-listing(
  [Principals and `Wire` where they can't work],
  read("../snippets/chapter-12/refused/tests/shop/notices.bynk")
    + "\n"
    + read("../snippets/chapter-12/refused/tests/shop/notices_system.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.test.wire_needs_system] Error: case `"a notice that is not JSON is
refused"` uses `Wire(...)` but is not a `system`-tier case \
Note: `Wire` hands raw, pre-validation input to the real boundary; promote the
case with `as system`, or pass a typed argument
]

#compiler-message[
[bynk.test.forged_needs_system] Error: case `"a forged notice is refused"`
drives `by Forged` but is a `unit`-tier case
]

#compiler-message[
[bynk.test.expired_needs_bearer_route] Error: `by Expired` sends an expired
token to a `Bearer` or `Oidc` seam, but this handler's route has no such seam
that refuses one \
Note: use `by Expired` on a route guarded by a `Bearer` or `Oidc` actor; on a
`Signature` route, `by Stale` sends a stale signature
]

Each refusal is the only error its case gets: the `expect r is Rejected(…)`
line after it is left alone, since `Rejected` is `HttpOutcome`'s, which only
a `system` case produces, and the fix is the tier.#footnote[
  Before Bynk 0.940.0 the `expect` line also got an error suggesting that the
  file consume the type `Rejected` belongs to, which was the wrong fix
  (#5264).
]

== Events, queues and cron <ix-12-events-queues-and-cron>

Chapter 10 drove the ledger's event subscriber at `system` and read the D1
table it wrote. Queues and cron work the same way.

#lead-in[
The inventory's two entry points that aren't routes:
]

#code-listing(
  [The delivery queue and the sweeper, at `system`],
  source-between(
    read(shop + "tests/shop/inventory_system.bynk"), "case \"a delivery the queue sends twice is stocked once\"",
    after: "case \"the sweeper's scheduled run gives back a hold older than fifteen minutes\"",
    last: "\t}",
  ),
  lang: "bynk",
)

`deliveries.message(d)` serialises the delivery as a producer would, sends it
through the queue's JSON round trip, and calls the Worker's real `queue` entry
with a batch of one. It answers with what the consumer did: `Ack`, `Retry`
with a reason, or `Undecodable` for a body that didn't decode, which is never
retried. `sweeper.schedule(…)` calls the `scheduled` entry with the cron
expression and the time the case gives. The sweeper measures its cutoff from
that time, so the case gives a time sixteen minutes after the hold, with no
clock to move.

Each address answers once its handler has finished, including any work the
handler left running, and a later call in the case sees what it wrote.

== WebSockets <ix-12-websockets>

The desk's staff watch returns arrive over a WebSocket, one connection per
open tab. A case opens the socket with a `TestConnection`, as a given member
of staff, and reads what was sent to it.

#lead-in[
A decision reaching the desk:
]

#code-listing(
  [The live desk, in process],
  source-between(
    read(desk + "tests/shop/returns.bynk"), "case \"staff decide a return, and the desk hears it\"",
    last: "\t}",
  ),
  lang: "bynk",
)

`live.open(tc, "tab-1") by Staff("sam")` runs the socket's `on open` with
`tc` as the connection, the tab from the route and `sam` as the caller, so
the case tests who may open it as well as what the desk sends. `live.close(tc)`
runs `on close`, as a tab going away would. In a `system` suite the same case
makes a real upgrade through the desk's Worker, presenting the identity
provider's token as a browser would, and `tc.sent()` holds the frames the
server wrote; the desk's `system` suite has one such case.#footnote[
  Before Bynk 0.923.1 a case could open a socket only as a `Bearer` caller,
  and the desk's staff are `Oidc`, so the desk's cases joined the `Desk` agent
  directly (#5189).
]

== What it costs <ix-12-what-it-costs>

A `system` suite is the slowest suite in the shop. Each case starts Workers,
and each call crosses a real boundary. Keep at `system` what needs the
boundary: the refusals, the credentials, the serialisation of a message. Keep
the rest at `unit`, where the same handler answers in a fraction of the time.

The failure principals test the seam Bynk generated, so they are mostly
checking Bynk. That is still worth a case per route. The thing they catch is
a route with the wrong actor, or none: a webhook that takes `Customer`, or
a staff route someone made public. That is a mistake in the shop, and the
table above turns it into a checklist a reviewer can read.

Nothing here runs against the real Cloudflare. A `system` case runs the
Workers in process, with the platform's doubles from chapter 9. Chapter 14
shows how the same cases go to a deployment, where only the public routes are
reachable, and which of the shop's cases can make that step.
