#import "../metadata.typ": book-meta

= Epilogue: What a green run proves <epilogue>

The shop's suite ends every run with a line of passes and no failures. This
book has spent fourteen chapters on what goes into that run. This epilogue is
about what comes out of it: what the green line proves, what it only
suggests, and what it can't speak to at all.

== What it proves

Some of a green run is proof, as far as the code it reached.

A case proves its scenario. "A charge over 1,000.00 is declined" ran, with
the values it names, and the claim held. Nothing more general follows from it,
and nothing less. That is why a case names one specific value and why its name
is a sentence: the report is a list of things that are true.

A contract, an invariant and a transition prove more, because they don't wait
to be asked. A `requires` or `ensures` held at every call the run made in a
test build. An `invariant` and a `transition` held at every commit, and they
go on holding at every commit in production, where a breach is a fault and
not a bad record. These are the claims that make every other test stronger:
a case that happens to place an order also checks that the order's lines
never change once it is opened.

A refusal proves its refusal. `violates`, `Rejected` and the failure
principals of chapter 12 claim that the system said no, and for which
reason. A suite that only shows the yes doesn't show the shop is safe. It
shows the shop is willing.

== What it samples

A property, a contract the runner attacks, and a history property check what
the runner drew. A green run says that the runner found no counterexample in
the values it tried, with the seed it used. It doesn't say there is none.
The runner now says when a sample was empty: chapter 5's filter that let
nothing through fails, and chapter 11's history reports a handler none of
whose steps changed anything. But chapter 11's cross-step property passed
runs in which a hold was sold and released again, because what it counted
couldn't see the sale.

So read a sampling rung's pass with its sample in mind. A property over
`Quantity` has drawn from a domain the type made small. A history over the
inventory has drawn runs in which a call that names an earlier call's order
is possible, not common, and whether its claim could have seen the bug is a
question the report doesn't answer. When a bug
needs one particular input, a case with that input is still the claim that
catches it, and the property is the claim that the rest of the domain behaves.

A history property never proves liveness. It checks what every state on a run
satisfied, never that a good state was eventually reached.

== What it can't see

A stub proves agreement with the declared seam, not with the thing behind it.
The shop's gateway stub says what the payments context does with a decline.
Whether the real processor sends one in the shape the adapter expects is the
adapter suite's claim, made against a recorded response, and that recording
was true on the day it was taken.

A `system` case runs the real Workers in process, with the platform's doubles.
It proves that the Workers agree with each other, through the real boundary,
with real tokens and real wire formats. It doesn't prove that Cloudflare
behaves like the doubles. `--against` is the step toward that, and it can run
only the cases that reach a deployment's public routes (chapter 14).

Coverage says what ran, and mutation says what would have been noticed, and
each is easy to over-read. A line can run without being checked, and a mutant
can survive because no case could ever kill it. Neither report is a gate in
the shop, because both need reading.

== What still needs a person

The runner can check a claim. It can't choose one. Every chapter came back to
the same question: what would a bug here break, and which rung would see it?
The suite is only as good as the answers. Bynk refuses some wrong answers,
such as an observation of something that isn't a seam, a history property
that only restates an invariant, or a stub whose value has the wrong type, but
it can't tell a suite that says
nothing important from one that says the right things.

A person reads the survivors and decides which are gaps and which are
equivalent, and writes the reason down where the next reader will look. A
person reads the prose above a doc example that has just failed, and fixes
the paragraph the example was for. A person decides that a percentage isn't
the point.

And a person keeps the book honest about the toolchain. This draft was checked
against Bynk #book-meta.bynk-version, and the appendix of issues lists what
the chapters found it couldn't yet do. Most were found by writing the book,
and nearly all were fixed before it was finished. When the pin moves, the gates in
this repository rerun every listing and every transcript against the new
release, and the chapters change where the runs do. A green run of those gates
proves the same narrow thing as the shop's: that the book says what Bynk did,
the last time anyone asked.
