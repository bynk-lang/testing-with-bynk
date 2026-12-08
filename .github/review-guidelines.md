# Review guidelines for *Testing with Bynk*

These are the maintainers' notes for reviewing a pull request here. The
repository is the source of a print-first practitioner's book on verifying a
Bynk system, typeset with Typst. It is organised by the predicate ladder (case,
contract, property, invariant and transition, history) and uses the finished
shop (`bynk-lang/shop`) as the system under test, with a companion project,
`snippets/returns-desk/`, for the browser-facing entry points. Most pull
requests change chapters, snippets or the notes, so a change is judged as
teaching and as evidence. `notes/brief.md` holds the reader, scope and
principles.

Skip what CI already enforces. Every listing, diagnostic, test run, HTTP
transcript, deploy plan and excerpt of generated code is produced by the real
toolchain and held by the gates in the README ("Keeping the listings true"):
`bynk check` against `snippets/EXPECTATIONS.tsv`, `bynk fmt --check`, the emit
gate's `tsc --strict`, `bynk test` with its quoted runs, `bynk dev` responses,
generated files, `bynk deploy --dry-run` plans, and the issues appendix. Read
the diff for what those gates can't see.

## The reader

A developer who has finished *Building with Bynk*, or built a Bynk service of
their own, and knows a conventional test stack: vitest or Jest, a mocking
library, fast-check or Hypothesis, Miniflare. They don't need persuading to
test at declared seams; they need to know where each claim goes.

## What matters most, in order

1. **Is the claim on the right rung?** The book's spine is the choice between
   case, contract, property, invariant, transition and history. Flag an
   example that uses a lower rung where a higher one states the claim better,
   a test that restates a contract, or a chapter that contradicts chapter 3's
   map.
2. **Does it teach?** Flag a construct used before it is shown, a step that
   skips what the chapter hasn't taught, or a term not explained where it
   first appears.
3. **Is it honest about what a run proves?** A property samples, a history is
   a sample of driven steps, a stub is only as true as its seam, and coverage
   isn't correctness. Flag a claim that a green run proves more than it does.
4. **Are the comparisons fair?** Each chapter opens with the TypeScript test
   a reader would otherwise write (vitest, `vi.mock`, fast-check, Miniflare).
   Flag a straw man, or code an experienced developer wouldn't write.
5. **Are the costs honest?** Each chapter ends with what the construct costs.
   Flag one that is too kind or too harsh.
6. **Pace and prose.** A chapter too long for one rung; unclear sentences,
   jargon before it is defined, and anything that reads as marketing.

Exact Bynk syntax is the online Bynk Book's job; link there rather than
restating it.

## Overlap with the other books

- Don't let a chapter retell *Architecture that compiles* ch. 9's argument
  (seams, realism as a setting, driving histories); one line and a citation is
  enough.
- Don't let a chapter repeat *Building with Bynk* ch. 11's tier walk-through,
  or rebuild the shop. The shop is used at its finished state.
- Don't reuse that book's pricing example or the reference's `Wallet`
  examples.

## The shop and the listings

- **The shop's source changes in the shop first.** A chapter that needs new
  source (a contract, a `migrate` step, the D1 read model) takes it from
  `bynk-lang/shop`, not from an edit made only here. Flag a `snippets/` copy of
  the shop whose `src/` differs from the shop commit recorded in
  `notes/source-map.md`, unless the chapter says why.
- **Listings are printed from the snippets.** A chapter that slices a file by
  hard-coded line ranges must re-derive every range when the file's lines
  shift, in the same pull request: a shifted range prints the wrong lines while
  the build still passes.
- **Quoted output** (runs, failure reports, responses, plans) is regenerated as
  `snippets/TRANSCRIPTS.tsv` says, never edited by hand. A deliberately failing
  run belongs in its own small project, so the shop's suites stay green.
- **Cited Bynk issues** appear in the issues appendix. Drafting is meant to find
  rough edges in the testing surface before 1.0: a workaround in a chapter
  should cite the issue filed for it.

## The pin

`BYNK_VERSION`, `bynk-version` in `metadata.typ`, and the `bynk-pin` mark in
the README move together, through the canary's pull request, once the
manuscript still describes the release. A hand-edited pin needs a reason, and
the prose that describes the old release (workarounds, cited issues) is swept
in the same change.

## Prose and typesetting

- British English (`en-GB`), and sentence case for titles and headings.
- Chapter files describe meaning, not page geometry; a new visual component
  belongs in `template.typ`, shared in style with the other two books.
- `notes/` is editorial planning: hold it to accuracy, not to the book's style.
- The prose is all rights reserved and the code MIT or Apache-2.0
  (`RIGHTS.md`); flag prose or artwork copied in from elsewhere.

## Severity here

- **Blocking:** a false claim about Bynk or what a test proves, a listing or
  quoted output that doesn't match what the toolchain produces, a hand-edited
  transcript, a shifted line range, shop source changed only here, or a chapter
  that uses what it hasn't taught.
- **Should fix:** a claim on the wrong rung, an unfair TypeScript comparison, a
  cost that isn't honest, a term used before it is explained, a pin moved
  without its prose, or overlap with the other books.
- **Nit:** wording, rhythm, typography and small style points. Keep these few.
