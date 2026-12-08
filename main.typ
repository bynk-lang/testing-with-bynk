#import "metadata.typ": book-meta
#import "template.typ": manuscript, part-page, recto-break, rights-page, title-page

#show: manuscript.with(meta: book-meta)

#title-page(book-meta)
#rights-page(book-meta)

#set page(numbering: "i")

#include "frontmatter/contents.typ"

#recto-break()
#include "frontmatter/preface.typ"

#recto-break()
#counter(page).update(1)
#set page(numbering: "1")

#part-page(1, [One predicate])

#counter(heading).update(0)
#set heading(numbering: "1")

#include "chapters/01-a-claim-is-a-predicate.typ"
#include "chapters/02-claims-about-failure.typ"
#include "chapters/03-choosing-the-rung.typ"

#part-page(2, [Values and domains])

#include "chapters/04-values-you-dont-care-about.typ"
#include "chapters/05-claims-over-a-domain.typ"
#include "chapters/06-contracts-the-runner-attacks.typ"

#part-page(3, [Seams and collaborators])

#include "chapters/07-stubs-at-the-declared-seam.typ"
#include "chapters/08-observation-without-spies.typ"
#include "chapters/09-time-latency-and-the-platform.typ"

#part-page(4, [State and the whole system])

#include "chapters/10-test-data.typ"
#include "chapters/11-steps-and-histories.typ"
#include "chapters/12-every-way-in.typ"

#part-page(5, [Trusting the suite])

#include "chapters/13-would-the-tests-notice.typ"
#include "chapters/14-tests-in-the-pipeline.typ"

#set heading(numbering: none)
#include "chapters/epilogue.typ"

#recto-break()
#include "backmatter/diagnostics.typ"

#recto-break()
#include "backmatter/cheat-sheet.typ"

#recto-break()
#include "backmatter/issues.typ"
