# returns-desk

The companion project for chapter 12, *Every way in*. One small Bynk project
with a single context, `shop.returns`: customers return an item, and staff
process returns. It is shop-shaped on purpose, so it can later move into the
shop as a fifth context when the shop gains a storefront (a 1.x addition to
the shop and *Building with Bynk* together).

One entry point per gap the shop leaves:

| Entry point | Where it appears |
| -- | -- |
| Static assets | `GET /returns`, a page from `embeds/returns.html`, and its stylesheet `assets/returns.css` |
| Form | `POST /returns` (`@form`): order id, sku and reason |
| Multipart | `POST /returns/photo` (`@multipart`): the photo form, buffered, `Photos.put` |
| Streamed body | `PUT /returns/:orderId/:sku/photo` (`@raw`, `Stream[Bytes]`): a large photo, `Photos.putStream` |
| Signed cookie | `Customer`, issued by `POST /session` in exchange for the shop's bearer token (`Shopper`) |
| `Oidc` | `Staff`, on the desk's routes: read a return, and approve or refuse it |
| WebSocket | `live?tab=…`: staff on the desk hear each return filed and decided, one connection per open tab |

The state is two agents: `Return`, keyed by the order line it sends back, and
`Desk`, which holds the staff's live connections. Photos go to one R2 bucket,
`Photos`; a return records its photo only after the photo is stored.

**Authenticated, not authorised.** Any signed-in customer can file a return
against any order line, and becomes its owner. Checking that the order is
theirs needs `shop.orders`, which this project does not consume. When the
desk moves into the shop, `request` is checked against the order's owner.

It has no `consumes` on the shop. `src/shop/values.bynk` is a copy of the
shop's `shop.values` at bynk-lang/shop@f1cf353; when the project moves into
the shop it is deleted, and the real one takes its place.

## Tests

`tests/shop/returns.bynk` runs below `system`: the agent's rules, then each
route with its caller given. `tests/shop/returns_system.bynk` runs the same
entry points through the Worker's router and auth seam, including the
failure principals for the cookie and the identity provider, a cross-site
form, and the refusals at the form, multipart and streamed boundaries.

## Known limits at Bynk 0.915.0

Both are fixed on Bynk's main branch (bynk-lang/bynk#5196, slice 1 of
bynk-lang/bynk#5189), so the next release should lift them:

- A case cannot open the `live` socket as `Staff`, an `Oidc` actor, at any
  tier: below `system` the generated test does not type-check, and at
  `system` only `Bearer` callers are presented. The unit cases join the
  `Desk` agent directly with `tc.connection()` instead, and the system suite
  has no WebSocket case.
- When the release lands, replace each join with
  `live.open(tc, "tab-1") by Staff("sam")`, and add a `system` case that watches the
  desk through a real upgrade.
