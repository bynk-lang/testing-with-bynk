#import "../metadata.typ": book-meta

= Preface <preface>

This is a short book about verifying a Bynk system: deciding what to claim
about it, where each claim belongs, and whether the suite you end up with
would notice a bug.

It is written for someone who has finished _Building with Bynk_, or built a
Bynk service of their own, and who knows a conventional test stack: vitest or
Jest, a mocking library, fast-check or Hypothesis, Miniflare. Most chapters
open with the TypeScript way of doing the thing, because that is what a reader
already knows and what Bynk's way should be measured against. You don't need
persuading that testing at declared seams is right. _Architecture that
compiles_ makes that argument. This book is about where each claim goes once
you agree.

The spine is the predicate ladder of chapter 3. A claim in Bynk is a pure
`Bool` whether it is an `expect` in a case, an `ensures` on a function, an
`invariant` on an agent or the body of a `property`. What changes from rung to
rung is what the claim is about, from one chosen value to every run of an
agent. Part I takes the case, and the ladder itself. Part II takes values,
domains and contracts. Part III takes collaborators, observation and time.
Part IV takes test data, histories and the whole system. Part V asks whether the
suite is any good.

The system under test is the shop from _Building with Bynk_, in its finished
form, with the additions this book needed made to the shop first, so that the
two books read the same code. The browser-facing entry points the shop doesn't
have yet live in a small companion project, the returns desk. Neither is
rebuilt here; the chapters read their tests.

Every listing, every refusal and every test run in this book was checked
against Bynk #book-meta.bynk-version by the gates in its repository, which
rebuild the snippets and rerun the transcripts. The book was drafted before
Bynk 1.0 partly to find the places where Bynk didn't yet do what a chapter
needed. Nearly all were fixed before it was finished, and the chapters
describe Bynk as it now is; the appendix of issues lists the few still open,
and the rest that writing the book found.

The online Bynk Book remains the testing reference, and _Building with Bynk_'s
chapter on testing remains the place to start. This book is the middle of the
subject that neither has room for.
