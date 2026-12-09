import { readFileSync } from "node:fs";
import { beforeEach, describe, expect, it } from "vitest";
import { db, resetDatabase } from "./support/db";
import { books, ledger } from "../src/ledger";
import { placeOrder, type OrderLine } from "../src/orders";
import { handleNotice } from "../src/payments";

// test/factories.ts: a factory with defaults, overridden per test.
function aLine(overrides: Partial<OrderLine> = {}): OrderLine {
  return { sku: "WDG-0001", qty: 3, cents: 2500, ...overrides };
}

// One database for the file, emptied and refilled before every test. A test
// that needs other rows adds them on top, and depends on what is already there.
beforeEach(async () => {
  await resetDatabase();
  await db.exec(readFileSync("test/seed.sql", "utf8"));
});

describe("payments", () => {
  it("reads a notice as the processor sends it", async () => {
    const notice = JSON.parse(
      readFileSync("test/fixtures/payment-captured.json", "utf8"),
    );
    expect(await handleNotice(notice)).toEqual({ ok: true, status: "captured" });
  });
});

describe("ledger", () => {
  it("reports a sku's sales from the rows", async () => {
    await db.exec(
      "INSERT INTO sales (order_id, sku, qty, cents, customer, status) VALUES ('o9', 'WDG-0001', 2, 5000, 'bob', 'placed')",
    );
    expect((await ledger.sales("WDG-0001")).orders).toBe(1);
  });

  it("loads books an older build stored", async () => {
    // Written by hand to look like the old format, one key per total, through
    // the store's own client, which nothing in the type system ties to the old
    // shape.
    await books.storage.put({ orders: 2, units: 5, cents: 9000 });
    expect(await books.totals("main")).toEqual({ orders: 2, units: 5, cents: 9000 });
  });
});

describe("orders", () => {
  it("returns the placed order", async () => {
    const view = await placeOrder("o1", aLine(), "alice");
    // Outside CI, the first run writes __snapshots__/ and passes.
    expect(view).toMatchSnapshot();
  });
});
