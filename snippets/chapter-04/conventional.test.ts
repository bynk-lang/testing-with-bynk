import { describe, expect, it } from "vitest";
import { Order, type OrderLine } from "../src/orders";
import { testStorage } from "./support";

let next = 0;

function anOrderId(): string {
  next += 1;
  return `order-${next}`;
}

function aLine(overrides: Partial<OrderLine> = {}): OrderLine {
  return { sku: "WDG-0001", qty: 3, cents: 2500, ...overrides };
}

describe("an order", () => {
  it("is decided once", async () => {
    const order = new Order(anOrderId(), testStorage());
    await order.open("alice", aLine());
    const again = await order.open("bob", aLine({ qty: 1 }));
    expect(again).toMatchObject({ err: expect.anything() });
  });

  it("refuses a line over 100,000.00", async () => {
    const order = new Order(anOrderId(), testStorage());
    const r = await order.open("alice", aLine({ qty: 1000, cents: 20000 }));
    expect(r).toMatchObject({ err: "too large" });
  });
});
