#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"

= Contracts the runner attacks <contracts-the-runner-attacks>

Chapter 3 put a contract on the ladder as the claim about one call: given
these arguments, this result. It showed the shop's two contracted functions,
and the `contract fakeCharge` line that appears in a run nobody wrote a test
for. This chapter looks at what that line does and doesn't prove, at what a
`requires` means when the deploy build drops it, and at when a contract is the
better place for a claim than a test.

== Checks in TypeScript <ix-06-checks-in-typescript>

#lead-in[
The fake processor as a TypeScript project might write it, with its tests:
]

#code-listing(
  [A checked function, in vitest],
  read("../snippets/chapter-06/conventional.test.ts"),
  lang: "typescript",
)

The function carries two kinds of check. The `throw` is a precondition, and it
runs in production. The `console.assert` is a postcondition, which the project
has decided costs too much in production, so it hides it behind an environment
variable. Neither is visible from a call site. The tests then check the same
rules again, at the values someone thought of: 100,000 and 100,001.

== The contract <ix-06-the-contract>

#lead-in[
`fakeCharge`, in `shop.payments`:
]

#code-listing(
  [`fakeCharge`, with its contract],
  source-between(
    read(shop + "src/shop/payments.bynk"), "fn fakeCharge(reference: String, cents: Int) -> Result[String, PayError]",
  ),
  lang: "bynk",
)

The contract is part of the declaration, between the signature and the body,
and each clause has a name. A `requires` is about the arguments, and is the
caller's to keep. An `ensures` can also see `result`, and is the function's to
keep. Both are the same kind of predicate an `expect` takes: pure, `Bool`, with
`implies` and `is`.

A contract is checked in two ways, and they find different bugs.

== At every call <ix-06-at-every-call>

In a test build, every call to `fakeCharge` checks the `requires` on the way in
and every `ensures` on the way out. A clause that fails stops the call with a
contract fault naming the clause, whichever case made the call and whatever it
claimed.

#lead-in[
A copy of the shop whose `fakeCharge` declines at the limit as well as over
it, `cents >= 100000` where the shop has `cents > 100000`, and three cases
against it:
]

#code-listing(
  [Three cases against an off-by-one],
  read("../snippets/chapter-06/off-by-one/tests/shop/charges.bynk"),
  lang: "bynk",
)

#code-listing(
  [The run],
  read("../snippets/chapter-06/off-by-one.txt"),
)

The case at the limit failed, and the case's own `expect` never ran. The call
broke `declines_over_the_limit` (it declined a charge that wasn't over the
limit), so the call faulted and the report names the clause, the arguments
and the result, `Err(Declined)`. It says which side of the `implies` held,
`result is Err(_)`, and which failed, `cents > 100000`.#footnote[
  Before Bynk 0.923.1 the report printed a `Result` as `[object Object]`
  (#5228).
]

The case of nothing failed for a different reason. A charge of 0 breaks
`a_charge_is_positive`, and a broken `requires` blames the caller: the case is
wrong, not `fakeCharge`. Its `expect r is Err(_)` claims something the contract
says no caller may ask. A case that wants to show what happens to a charge of
nothing has to show it where it can happen, at a boundary that checks it. In
the shop that is the order's line, whose `cents` is a `Cents`, so a request
for a line at 0 is a `400` before any charge is made.

== By the runner <ix-06-by-the-runner>

The off-by-one run has a fourth line: `✗ contract fakeCharge`. That is the
runner's attack. For each contracted function the suite can reach, it
generates arguments the way `for all` does, throws away those that break a
`requires`, calls the function, and checks every `ensures`. It is the property
of chapter 5, written for you from the contract.

It found the bug on its fourth case, at exactly 100,000. Nothing in the type
says 100,000 is special; only the contract does, and the attack reads it.
Besides drawing a plain `Int` across every power of ten, it tries each integer
literal the clauses name, one below it and one above it, so a limit written in
the contract is a value the attack always tries.#footnote[
  Before Bynk 0.923.1 the attack read nothing from the contract, and a plain
  `Int` was almost never drawn between 1,000 and 100,000, so this run passed
  against the bug (#5227).
]

#lead-in[
A limit typed wrong by more is found the same way. Here the copy declines
everything over 100:
]

#code-listing(
  [The attack, failing],
  read("../snippets/chapter-06/wrong-limit.txt"),
)

The report has the shape of a failed property: the cases it took, the seed,
the shrunk counterexample, and the clause. `cents = 101` is as small as a
counterexample gets, one over the wrong limit.

So the two checks split the work. The attack finds what is wrong across the
range of the types and at the edges the contract names; the call guard turns
every case into a check of every clause, at the values the case chose. A
boundary that matters still deserves a case a reader can see. The shop has
one: "the limit itself is approved" in `tests/shop/payments.bynk` authorises
exactly 100,000, and with the off-by-one contract its call fails at the guard.
The case need claim nothing of its own: the contract does the judging. And
an edge the contract computes, rather than writing as an integer or naming as
an `Int` constant, is not one the attack knows to try.

== When the runner doesn’t attack <ix-06-when-the-runner-doesnt-attack>

The runner attacks a function whenever it can draw every parameter, records,
sums, lists and `Option`s included. The shop's `total` takes an `OrderLine`,
and its run has a `contract total` line: the attack draws whole lines.#footnote[
  Before Bynk 0.923.1 the runner attacked only functions whose parameters were
  all plain or refined types, and skipped `total` without saying so (#5214).
]

The rule to take away is to look for the line. A contracted function with no
`contract` line in the run is checked only where the tests call it.

== Not in production <ix-06-not-in-production>

`bynk compile`, the deploy build, leaves the contract out. The deployed
`fakeCharge` is its body and nothing else: no check on the way in, none on the
way out. Contracts cost nothing in production, and change nothing there.

That makes a `requires` a statement about the program, not a defence against
its input. `fakeCharge` with a charge of 0 in production does whatever its body
does with 0. The guarantee is that no call in the shop makes such a charge,
and the tests check it only for the calls they make. What makes the promise
hold for every call is a type at the call site: the charge amount comes from
`total`, which returns a `Cents`. Anything that arrives from outside,
where nobody can promise what it holds, is the boundary's to check, and Bynk's
boundary checks are the refined types: a request whose amount isn't a `Cents`
is a `400` before a handler runs, in production as in tests.

So: a refinement for what the world may send; a `requires` for what the code
promises itself.

== A contract or a test <ix-06-a-contract-or-a-test>

An `ensures` beats a test when the claim is about each call's result and can
be said without naming particular values. It is checked at every call any
test makes, so it can't be forgotten in a new case, and it is attacked across
the domain where the runner can reach. It also stays with the function, so a
reader learns the rule where the code is.

A case beats a contract for a value that matters: the limit itself, the
example in a bug report, the order a customer complained about. A property
beats both when the claim relates two calls, which no single call can check.

And a test that says what a contract already says is the one to delete.
Chapter 3's restates check, `bynk.contract.restated_by_test`, points it out:
it refuses a case or a property whose `expect` only repeats an `ensures`.

== What it costs <ix-06-what-it-costs>

A contract costs a clause the function must always keep, which is a stronger
promise than a test makes, and harder to change. Loosen `fakeCharge`'s limit
and the contract changes with it; a test of the old limit would have been
edited anyway.

It costs some time in every test build, since every call checks every clause.
For the shop that is nothing. For a function called in a tight loop it could
be noticed, and it is still never paid in production.

And it costs some honesty about what the attack covers. A green
`contract fakeCharge` means that no draw broke a clause. It doesn't mean the
draws reached the edges the contract names. Put a case at each of those.

That ends Part II. The values a test needs, the domains it draws from and the
contracts it leans on were all about pure functions. Part III turns to the
code those functions sit in: services that call other contexts, and the seams
where a test replaces them.
