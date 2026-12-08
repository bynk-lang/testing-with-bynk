import fc from "fast-check";
import { describe, expect, it } from "vitest";
import { total, type OrderLine } from "../src/orders";

// The domain, written a second time: what a sku, a quantity and a price are.
const sku = fc.stringMatching(/^[A-Z]{3}-[0-9]{4}$/);
const quantity = fc.integer({ min: 1, max: 1000 });
const cents = fc.integer({ min: 1, max: 10_000_000 });
const line: fc.Arbitrary<OrderLine> = fc.record({ sku, qty: quantity, cents });

describe("total", () => {
  it("accepts a smaller order whenever it accepts a larger one", () => {
    fc.assert(
      fc.property(line, quantity, (l, more) => {
        fc.pre(more >= l.qty);
        const larger = total({ ...l, qty: more });
        return !larger.ok || total(l).ok;
      }),
    );
  });

  it("doesn't depend on the sku", () => {
    fc.assert(
      fc.property(line, sku, (l, other) => {
        expect(total(l)).toEqual(total({ ...l, sku: other }));
      }),
    );
  });
});
