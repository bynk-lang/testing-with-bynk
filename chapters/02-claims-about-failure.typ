#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"

= Claims about failure <claims-about-failure>

Most of a suite is about things going wrong. Stock runs out, a card is
declined, a hold expires while the payment is taken, a collaborator falls
over. In TypeScript all of these are one of two things, and a test has to know
which: a value the function returns, such as `{ err: "insufficient" }`, or an
exception it throws. The first is checked with `toEqual`; the second with
`toThrow`, `rejects`, or a `try` around the call.

Bynk makes the same split, and makes it in the type. An error a caller can act
on is a `Result`, and its `Err` is a value like any other. Everything else is
a _fault_: untyped, not catchable by any handler, and answered in production
with a `500`. The test vocabulary follows the split. Errors are claimed with
`is`, the same as any value; faults are claimed with `faults`; and the one
fault the shop deliberately raises, an agent refusing a bad commit, is claimed
by name with `violates`.

== Failure in vitest <ix-02-failure-in-vitest>

#lead-in[
Three failures from the shop, tested in vitest:
]

#code-listing(
  [Failure, in vitest],
  read("../snippets/chapter-02/conventional.test.ts"),
  lang: "typescript",
)

The first test depends on how the error is encoded. The second and third
depend on the call throwing, and the third on the message saying the right
thing. Nothing in the types says which functions return errors and which
throw them; the test author learns it by reading the code, and the test breaks
if the code moves an error from one side to the other.

== An error is a value <ix-02-an-error-is-a-value>

`Inventory.reserve` returns `Result[(), StockError]`. A reservation over the
stock is `Err(Insufficient)`, and that is a value: the case binds it and
states a claim about it, the way chapter 1's cases did with numbers.

#lead-in[
From `tests/shop/inventory.bynk`:
]

#code-listing(
  [An error, claimed with `is`],
  source-between(
    read(shop + "tests/shop/inventory.bynk"), "case \"reserving more than is available is refused and takes nothing\"",
  ),
  lang: "bynk",
)

`expect held is Err(_)` claims that the reservation failed, whatever the
reason. Today there is only one reason, since `StockError` has one variant, but
`expect held is Err(Insufficient)` still says more. It passes today, and it
would fail the day `reserve` started refusing for some other reason, which is
the day the test should fail. Chapter 13 shows how to find claims like
`Err(_)` that a change to the code could slip past.

The case goes on past the error, and it should. A refused reservation that took
three units anyway would be a worse bug than a refused one, so the case checks
that `available` and the holds are unchanged. A claim about failure is usually
two claims: that it failed, and that it left things as they were.

#lead-in[
`is` can bind what it matches. From `tests/shop/orders.bynk`:
]

#code-listing(
  [A binding that outlives its `expect`],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "case \"a placed order reserves the stock, charges the total, then commits\"",
  ),
  lang: "bynk",
)

`expect r is Created(v)` claims the response is a `201`, and binds its body as
`v` for the rest of the case. If the claim fails, the case ends there, so `v`
is never used unbound. This replaces the TypeScript habit of an assertion
followed by a cast, and Bynk's own older form, a `match` whose other arm is
`expect false`.#footnote[
  The Bynk Book's testing reference, “Names an `is` binds stay bound”.
]

The rest of the case is observation: what the order matches (chapter 10),
which calls the handler made and in what order (chapter 8). For now, `v` is
the bound body, and the snapshot is a claim about it.

== `?` in a case <ix-02-question-in-a-case>

Sometimes an error isn't the subject of the case at all; it is in the way. A
case that needs a `Sku` from text has to get past `Sku.of`, which returns a
`Result`, before it can say anything about the order.

#lead-in[
From `tests/shop/orders.bynk`:
]

#code-listing(
  [`?` in a case],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "case \"a sku from a request is checked, and the line built from it is valid\"",
  ),
  lang: "bynk",
)

A case returns no `Result`, so `?` has nowhere to send an `Err`. Instead it
fails the case, reporting the expression and the error it met. On `Ok` it
yields the value, as it does in a handler. `?` says "this step should work,
and if it doesn't, the case is wrong", without a `match` to say it. The last
line is the other kind of claim: `Sku.of("widget")` failing is the point, so
it is an `expect … is Err(_)`, not a `?`.

== A fault is not a value <ix-02-a-fault-is-not-a-value>

A fault is what happens when something fails that no caller could handle: a
collaborator that throws, an agent that can't be reached, a commit an
invariant refuses. It isn't in any type, and no handler can catch it. It ends
the request, and the caller gets a `500` with nothing in it to act on.

#lead-in[
To claim one, give `expect` the call and the word `faults`. From
`tests/shop/payments.bynk`:
]

#code-listing(
  [A fault, claimed],
  source-between(
    read(shop + "tests/shop/payments.bynk"), "case \"a gateway that faults faults the charge, and records nothing\"",
  ),
  lang: "bynk",
)

`stub Gateway.authorise(_, _) fails` makes the adapter fault, as a real one
would on a bug or a broken connection; chapter 7 takes stubs in full. The
claim holds when the call faults, for any reason. The second `expect` is the
"left things as they were" half again: the charge didn't log the fault as an
unavailable processor or a timeout, because it never got that far.

#lead-in[
The orders suite makes an agent busy instead:
]

#code-listing(
  [A busy agent faults the request],
  source-between(
    read(shop + "tests/shop/orders.bynk"), "case \"a busy order faults the request before any stock is reserved\"",
  ),
  lang: "bynk",
)

`stub Order.open(_, _) unreachable` is the answer a Durable Object gives when
it is overloaded. A plain call to it faults, so the request does, and the case
checks that it did so before any stock was reserved.

#lead-in[
A fault is a claim about a call, not a value. Bind the call first, as you
would with `rejects` in vitest, and the compiler stops you:
]

#code-listing(
  [A fault claimed about a result],
  read("../snippets/chapter-02/bound-fault/tests/shop/stock.bynk"),
  lang: "bynk",
)

#compiler-message[
[bynk.expect.faults_not_effect] Error: `faults` claims that an effectful call
throws, but this is not a call
]

By the time `r` is bound the call has run, and its fault, if it had one, has
already ended the case. `faults` takes the call itself, so it can run it and
watch.

== A refusal, by name <ix-02-a-refusal-by-name>

`faults` accepts any fault, which is too generous for the one the shop raises
on purpose. `Inventory`'s invariant refuses any commit that leaves
`available` negative. A case that means to show that, and claims only
`faults`, would also pass if a stub failed, or if some other invariant
refused the commit first.

#lead-in[
`violates` names the declaration that refused it. From
`tests/shop/inventory.bynk`:
]

#code-listing(
  [A refusal, claimed by name],
  source-between(
    read(shop + "tests/shop/inventory.bynk"), "// The invariant refuses a commit that would leave stock negative.",
  ),
  lang: "bynk",
)

The claim holds only when `available_non_negative` refused the commit. Any
other outcome fails it with what happened instead: the call returned, it
faulted some other way, or a different invariant refused it.

The `seed` is there because no handler can produce negative stock: `reserve`
guards for it, and no other handler takes stock away. The case starts from a record
that is already wrong, as a bad migration or a hand edit could leave one, and
shows that the agent won't commit onwards from it. Chapter 10 takes up
seeding. A transition is claimed the same way, by its name.

== Reading the reports <ix-02-reading-the-reports>

#lead-in[
Three of those claims, each set up to fail:
]

#code-listing(
  [Three claims about failure, set up to fail],
  read("../snippets/chapter-02/broken/tests/shop/stock.bynk"),
  lang: "bynk",
)

#lead-in[
The run:
]

#code-listing(
  [The run, failing],
  read("../snippets/chapter-02/failures.txt"),
  lang: "text",
)

A failed `is` reports the value it tested: `held was …`. A failed `?` reports
the error it met, here the refinement `Sku` checks, with the pattern and the
text that failed it. A failed `violates` says what happened instead. Each
report says enough to start on the bug without running the case again.

A sum is printed as Bynk would write it, `Err(Insufficient)`.#footnote[
  Before Bynk 0.923.1 it was printed in the runtime's tagged form,
  `{"tag":"Err","error":{"tag":"Insufficient"}}`.
] A record is not, yet: the error the `?` met prints with its field names
quoted, as JSON, though the `Matches(…)` rule inside it is written as Bynk
would. The printer isn't the same in every report at
#book-meta.bynk-version, and chapter 8 shows another record printed the
Bynk way (#5438). Read either form as the value it is.

== What it costs <ix-02-what-it-costs>

The split between errors and faults is the code's, so the tests can't blur
it. If `reserve` started faulting when it ran out of stock, instead of
returning `Err(Insufficient)`, every case that claims the error would fail,
and should: the change would turn a `409` into a `500`. That is a feature, and
it costs a test edit whenever the split moves.

A fault carries nothing. `faults` can't claim what the fault said, only that
there was one, so a case that wants to know _why_ a call faulted has only the
observations around it (chapter 8) and, for a refused commit, `violates`. And
a fault can't be claimed across the wire: at `system` it arrives as an empty
`500`.

Cases are claims about the values you chose. The next chapter asks, of every
claim in this part, whether a case is the right place for it.
