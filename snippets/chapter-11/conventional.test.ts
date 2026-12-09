import fc from "fast-check";
import { describe, it } from "vitest";
import { Inventory } from "../src/inventory";

// The model: what the test believes the stock should be.
type Model = { available: number; held: Map<string, number>; stocked: number };

// Checked after every command: stock never exceeds what came in.
async function neverFromNothing(m: Model, inv: Inventory) {
  if ((await inv.level()) > m.stocked) throw new Error("stock from nothing");
}

class Restock implements fc.AsyncCommand<Model, Inventory> {
  constructor(readonly qty: number) {}
  check = () => true;
  async run(m: Model, inv: Inventory) {
    await inv.restock(this.qty);
    m.available += this.qty;
    m.stocked += this.qty;
    await neverFromNothing(m, inv);
  }
  toString = () => `restock(${this.qty})`;
}

class Reserve implements fc.AsyncCommand<Model, Inventory> {
  constructor(readonly order: string, readonly qty: number) {}
  check = (m: Readonly<Model>) => !m.held.has(this.order);
  async run(m: Model, inv: Inventory) {
    const r = await inv.reserve(this.order, this.qty);
    if (r.ok) {
      m.available -= this.qty;
      m.held.set(this.order, this.qty);
    }
    await neverFromNothing(m, inv);
  }
  toString = () => `reserve(${this.order}, ${this.qty})`;
}

class Release implements fc.AsyncCommand<Model, Inventory> {
  constructor(readonly order: string) {}
  check = () => true;
  async run(m: Model, inv: Inventory) {
    await inv.release(this.order);
    m.available += m.held.get(this.order) ?? 0;
    m.held.delete(this.order);
    if ((await inv.level()) !== m.available) throw new Error("released wrongly");
    await neverFromNothing(m, inv);
  }
  toString = () => `release(${this.order})`;
}

// Commit is written the same way. The order ids come from a pool of three, so
// that a release often names an order an earlier reserve held.
const order = fc.constantFrom("o1", "o2", "o3");
const qty = fc.integer({ min: 1, max: 5 });

describe("inventory", () => {
  it("never makes stock from nothing", async () => {
    await fc.assert(
      fc.asyncProperty(
        fc.commands([
          qty.map((q) => new Restock(q)),
          fc.tuple(order, qty).map(([o, q]) => new Reserve(o, q)),
          order.map((o) => new Commit(o)),
          order.map((o) => new Release(o)),
        ]),
        async (cmds) => {
          const setup = () => ({
            model: { available: 0, held: new Map(), stocked: 0 },
            real: new Inventory(),
          });
          await fc.asyncModelRun(setup, cmds);
        },
      ),
    );
  });
});
