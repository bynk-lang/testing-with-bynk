import { describe, expect, it } from "vitest";
import fc from "fast-check";
import { Inventory, Order, total } from "../src/orders";
import { orderLine, testStorage } from "./support";

const widgets = { sku: "WDG-0001", qty: 3, cents: 2500 };

describe("total", () => {
  it("is the quantity times the price", () => {
    expect(total(widgets)).toEqual({ ok: 7500 });
  });

  it("refuses an order only when it is over 100,000.00", () => {
    fc.assert(
      fc.property(orderLine(), (line) =>
        "ok" in total(line) || line.qty * line.cents > 10_000_000,
      ),
    );
  });

  it("accepts a smaller order whenever it accepts a larger", () => {
    const qty = fc.integer({ min: 1, max: 1000 });
    fc.assert(
      fc.property(orderLine(), qty, (line, more) => {
        fc.pre(more >= line.qty);
        const larger = total({ ...line, qty: more });
        return !("ok" in larger) || "ok" in total(line);
      }),
    );
  });
});

describe("Order", () => {
  it("stays cancelled once cancelled", async () => {
    const order = new Order(testStorage());
    await order.open("alice", widgets);
    await order.confirm();
    await order.cancel();
    await order.confirm();
    expect((await order.view()).status).toBe("cancelled");
  });
});

describe("Inventory", () => {
  it("never lets stock go negative", async () => {
    const stock = new Inventory(testStorage());
    await stock.restock(2);
    const held = await stock.reserve("o1", 3);
    expect(held).toEqual({ err: "insufficient" });
    expect(await stock.level()).toBe(2);
  });
});
