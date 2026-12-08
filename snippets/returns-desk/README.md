# returns-desk (placeholder)

The companion project for chapter 12, *Every way in*. Not yet built: it
follows Bynk 0.915.0 and the shop's update to it.

One small Bynk project with a single context, `shop.returns`. Customers return
an item; staff process returns. It is shop-shaped on purpose, so it can later
move into the shop as a fifth context when the shop gains a storefront (a 1.x
addition to the shop and *Building with Bynk* together).

One entry point per gap the shop leaves:

| Entry point | Where it appears |
| -- | -- |
| Static assets | The returns page and its stylesheet |
| Form | `POST /returns`: order id, sku and reason |
| Multipart and streamed body | A photo of the damaged item, streamed to R2 |
| Signed cookie | The customer's session after sign-in, as a `SignedCookie` actor |
| `Oidc` | Staff sign in through an identity provider |
| WebSocket | Staff watch new returns arrive live |

About 300 to 400 lines of Bynk and a similar amount of tests, with a `Return`
agent and one R2 bucket. No `consumes` on the shop: it copies the few
`shop.values` types it needs, or takes `shop.values` as a path dependency.

Known limit: a `system` case that opens a WebSocket can sign in only as a
Bearer caller; an `Oidc`, `SignedCookie` or actor-sum `open` fails there
(bynk-lang/bynk#5189). The staff live view will meet it.

There is deliberately no `bynk.toml` here yet, so the snippet gates skip this
directory until the project exists.
