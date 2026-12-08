# Source map

Where each chapter's code lives. Nothing is drafted yet; this records the
convention to follow.

## Convention (proposed)

- **The system under test is the finished shop.** A chapter's project is a
  copy of `bynk-lang/shop` at the commit the book pins, under
  `snippets/chapter-NN/shop/`, with the chapter's own suites added under its
  `tests/`. A chapter that needs a refusal or a deliberately failing run adds a
  small project beside it (`snippets/chapter-NN/<name>/`), listed in
  `snippets/EXPECTATIONS.tsv` or `snippets/TRANSCRIPTS.tsv`.
- **Record the shop commit.** Each chapter's `shop/` copy should come from one
  shop commit, noted in the table below, so a later shop change can be swept
  through. A script that checks the copies against the shop is a follow-up.
- **The returns desk** lives once, at `snippets/returns-desk/`, and chapter 12
  reads it directly.
- **Quoted runs** come from `bynk test .` and are listed in
  `snippets/TRANSCRIPTS.tsv` with kind `test`; `scripts/check-book-tests.sh`
  diffs them on every build.

| Ch | Snippet projects | Shop commit | Book pages to link |
| -- | -- | -- | -- |
| 1 | | | reference/testing; concepts/testing/philosophy |
| 2 | | | |
| 3 | | | |
| 4 | | | |
| 5 | | | |
| 6 | | | |
| 7 | | | |
| 8 | | | |
| 9 | | | |
| 10 | | | |
| 11 | | | |
| 12 | `returns-desk` | f1cf353 (`shop.values` only) | reference/http (forms, multipart, streamed bodies, cookies); reference/actors; reference/websocket; reference/assets; reference/testing |
| 13 | | | |
| 14 | | | |
