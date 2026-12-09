#import "../template.typ": code-listing, compiler-message, lead-in, source-between
#import "../metadata.typ": book-meta

#let shop = "../snippets/shop/"

= Would the tests notice? <would-the-tests-notice>

The shop's suites pass. Every chapter so far has added a claim and a case,
and each failure the book has shown was a bug planted on purpose. A green run
says the claims hold. It doesn't say whether the claims reach the code, or
whether they would fail if the code were wrong.

This chapter asks the suite two questions about itself. Which lines of the
shop did it run? And if a line were changed, would a case fail? Bynk answers
the first with `--coverage` and the second with `--mutate`, and the shop's
answers changed its tests.

== Measuring a suite in TypeScript <ix-13-measuring-a-suite-in-typescript>

A TypeScript project measures coverage with vitest's coverage provider, V8
or Istanbul, configured in `vitest.config.ts` with the files to include and
the ones to leave out. Mutation testing is a second tool, usually Stryker,
with its own configuration file, a plug-in for the test runner, and a list of
which files to mutate. Each tool reads the TypeScript, so the generated code a
framework adds, a decorator's output or a bundler's helpers, is counted unless
someone excludes it.

The two tools are worth having, and most teams don't set up the second. Bynk
builds both into `bynk test`: they read the same project, the coverage is
reported against `.bynk` lines rather than the TypeScript Bynk generates, and
the mutations are made to the Bynk source.

== What ran: `--coverage` <ix-13-what-ran>

`bynk test --coverage` runs the suites as usual, then reports which lines of
each source file ran. Before this chapter, the row for the orders context
read:

#code-listing(
  [The orders context, before],
  read("../snippets/chapter-13/uncovered.txt"),
  lang: "text",
)

Seventy-seven per cent is a number, and the number isn't the point. The list
is. Lines 318 to 327 are the body of `POST /orders/:id/cancel`, the route a
customer uses to cancel an order. No case in any suite had called it. Chapter 6
of the guide gave the order its cancel, chapter 11 of this book made
cancelling a transition, and the transitions have been checked on every commit
since. Yet no suite ever sent the request that cancels an order and gives
its stock back. The end-to-end script in the shop's repository does, so the route
worked. But nothing in `bynk test` would have noticed if it stopped.

The other gaps are the same kind. Lines 305 to 309 are `GET /orders/:id`
answered for the order's owner; the only cases that called it were the
refusals in chapter 12, which never reach the handler. Line 241 is the `409`
for an order id that is already in use. Lines 347 to 349 are the admin's
restock route.

#lead-in[
Four cases now drive them:
]

#code-listing(
  [What coverage asked for],
  source-between(
    read(shop + "tests/shop/orders.bynk"),
    "case \"an order id already used is refused, and nothing is reserved again\"",
    after: "case \"an admin restocks a sku\"",
  ),
  lang: "bynk",
)

They test what a customer would notice: cancelling twice is a `409`, and the
second attempt gives nothing back; someone else's order is a `404`, and its
stock stays sold. Each case states a claim, and coverage only pointed at the
lines it should be about.

#lead-in[
The whole table, after:
]

#code-listing(
  [The shop's coverage],
  read("../snippets/chapter-13/coverage.txt"),
  lang: "text",
)

Three rows are not the shop's. `bynk.bynk`, `cloudflare.bynk` and
`types.bynk` are Bynk's own declarations of its capabilities and types, and at
#book-meta.bynk-version the table lists them and counts them in the total
(#5268). Read the `src/` rows.

What is left in `orders.bynk` is worth reading too, because not every
uncovered line is a missing case. Line 20 is the `Admin` actor's predicate,
that the token carries an `admin` claim. A `unit` case writes
`by Admin("root")` and is given an admin, so only a `system` case, with a
real token, runs the predicate. The shop's `system` cases do, but at
#book-meta.bynk-version `--coverage` doesn't count what runs inside the
in-process Workers of a `system` case (#5281). Every row here is what
the other tiers ran, and a route tested only at
`system` reads as never run. Lines 200 and 203 turn a pending and a
rejected status into text for a view, and line 308 is the `404` for an order
nobody may see. Each could have a case. The question to ask of each line is
whether a bug there would matter, and whether any case would show it. A
percentage can't answer that.

== What coverage can't say <ix-13-what-coverage-cant-say>

A line that ran is not a line that was checked. The payment fake's `if` ran in
every case that charged through the fake, and so would `if cents >= 100000`. Coverage would give
both the same row. Whether a case fails when the line is wrong is a different
question, and coverage is silent on it.

== Would a change be noticed: `--mutate` <ix-13-would-a-change-be-noticed>

`bynk test --mutate` asks that question directly. It makes one small change
to the source at a time, a mutant: `>` becomes `>=`, `&&` becomes `||`, a
condition becomes `true` or `false`. It runs the suites that exercise the
changed declaration against each mutant. A mutant that makes a case fail is
killed. One that every case still passes has survived, and the report lists
it. Nothing in the working tree is written, and the unmutated suites must pass
first.

The shop's CI mutates everything: sixty mutants, in about four minutes on four
jobs. One declaration is enough to read.

#lead-in[
The fake payment processor, from chapter 6:
]

#code-listing(
  [`fakeCharge`],
  source-between(read(shop + "src/shop/payments.bynk"), "fn fakeCharge"),
  lang: "bynk",
)

#lead-in[
Mutating it alone, with `--mutate --only shop.payments.fakeCharge`:
]

#code-listing(
  [Seven mutants],
  read("../snippets/chapter-13/fake-charge.txt"),
  lang: "text",
)

The body's mutants are all killed. Making the limit `>=`, or the condition
always `true` or always `false`, fails a case, so the suite would notice a
change to what the fake does. The fourth mutant turns `==` into `!=` in the
third `ensures`. It is killed too, because chapter 6's checked contract fails
on the first approved charge. The first mutant is killed as well, but only
since the shop gained a case for it, which the next section shows.

== Reading a survivor <ix-13-reading-a-survivor>

A survivor is a question: is there an input on which the mutant and the
original disagree? If there is, the suite is missing the case that uses it,
and the survivor is a gap. The usual one is a boundary. A `<` that survives
becoming `<=` means no case tries the two values equal. Add that case and the
mutant dies. If there is no such input, the mutant is equivalent: it changes
the text and not the behaviour, and no case could kill it.

The first mutant here survived until the shop had the case below. It weakens the
`requires`: `cents > 0` becomes `cents >= 0`, and the mutant lets a charge of
nothing through. That is a real change, so some input should show it, and one
does: 0. The suites never charged 0, because `authorise`, the only way in,
takes `Cents`, whose refinement starts at 1. But the provider that calls
`fakeCharge` takes a plain `Int`, and a case can call the provider.

#lead-in[
The case that kills it, from `tests/shop/payments.bynk`:
]

#code-listing(
  [A boundary at nothing],
  source-between(read(shop + "tests/shop/payments.bynk"), "// No caller can charge nothing"),
  lang: "bynk",
)

The case claims only that the call faults. It would rather name
`a_charge_is_positive`, as `violates` names an agent's rule, but at
#book-meta.bynk-version `violates` takes only an agent's rules, and a
function's precondition can't be claimed by name (#5274). `faults` is enough
to kill the mutant: with `>=`, the charge is approved and nothing faults.

Whether the case is worth keeping is a judgement, and the mutant only asked
the question. No caller sends 0 today. Chapter 3 deleted a property that
restated a contract, because the runner already attacks contracts. This is
not that: the attack keeps inside the `requires`, so it never tries 0, and
this is the one specific value that chapter said to keep a case for instead.
It earns its place because the boundary isn't where the bound is. `Cents` keeps 0 out at `authorise`, but
the provider and the fake take a plain `Int`, and a new caller of the provider
would get no help from the type. The case holds the fake to its own rule
wherever it is called from. Had the bound been in `fakeCharge`'s parameter
type, the mutant would have been the thing to explain, not the case to
write.

The two survivors left are equivalent, and for a reason worth knowing. Each
is inside an `ensures`, and each makes the clause weaker. `result is Err(_)
implies cents > 100000` becoming `cents >= 100000` still holds for every
charge the unchanged body declines. A weaker promise is kept wherever the
stronger one was. While the body is unchanged, no case can make the weaker
clause fail. The fourth mutant was killed because `!=` made its clause one
the body breaks on every approved charge.

The shop's full report has four survivors, and the other two are the same
kind. One is in `total`'s `ensures`. The other is in the order's transition
`line_is_fixed_once_opened`, whose consequent `&&` becomes `||`.
A weakened transition can be killed, but only by a case that `violates` it,
and no handler of `Order` comes near changing a line once it is opened, so
there is no such case to write.

At #book-meta.bynk-version `--mutate` makes these weakening mutants in rules
anyway, and `[test.mutate]` can exclude a whole declaration but not one of
its clauses (#5269). Excluding `payments.fakeCharge` would drop its body's
mutants, which are the ones that matter.

#lead-in[
So the shop records its answer in `bynk.toml`, beside the setting:
]

#code-listing(
  [The survivors, explained],
  source-between(read(shop + "bynk.toml"), "# Four mutants survive", last: "[test.mutate]"),
  lang: "toml",
)

That is what to do with an equivalent survivor: say why, where the next
reader of the report will look. A survivor nobody has explained is a gap until
someone shows that it isn't.

The report has two more counts. A mutant "not covered by any suite" is in a
declaration no suite exercises, the same finding coverage makes, made
declaration by declaration. An "invalid" mutant is one that couldn't be built
and run, and it counts for nothing either way. The shop's report has two, both
an `if` on a local `Bool` made `true`.

== In the pipeline <ix-13-in-the-pipeline>

The shop's CI publishes both reports on every pull request, in the job's
summary, and neither is a gate. A coverage gate rewards cases that run lines
without claiming anything about them. A mutation gate, `--mutate-fail-under`
with a percentage, would fail on the four equivalent survivors until someone
excluded them, and at #book-meta.bynk-version excluding them costs the
mutants worth having.

A report a reviewer reads is the right weight for both. A pull request that
adds a route and no case shows up as a new run of uncovered lines. One that
changes a comparison without a boundary case shows up as a new survivor.
On a larger project, `--changed origin/main` mutates only the files a branch
changed, and `--mutate-jobs` spreads the mutants over the machine's cores
without changing the report.

== What it costs <ix-13-what-it-costs>

Coverage costs little: it is the ordinary run, with the runtime counting
lines. Mutation costs a run of the affected suites per mutant. Sixty mutants
is four minutes for the shop, and a project ten times the size pays ten times
as much, which is why `--changed` and `--only` exist.

The larger cost is reading. Every survivor needs a decision, a case or an
explanation, and the explanations have to be kept true as the code changes.
That is still cheaper than the alternative, which is believing a suite that
never ran the cancel route.

Neither tool says whether the claims are the right ones. Coverage says the
suite reached a line, and mutation says it would notice a small change there.
Whether "cancelling twice is a `409`" is what the shop should do is still a
question for a person. The next chapter takes the suite out of the
developer's machine and into the pipeline.
