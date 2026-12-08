import { describe, expect, it, vi } from "vitest";
import { Inventory } from "../src/inventory";
import { placeOrder } from "../src/orders";
import { gateway } from "../src/gateway";
import { testStorage, widgets } from "./support";

describe("failure", () => {
  it("refuses a reservation over the stock", async () => {
    const stock = new Inventory(testStorage());
    await stock.restock(2);
    const held = await stock.reserve("o1", 3);
    expect(held).toEqual({ err: "insufficient" });
  });

  it("faults the charge when the gateway throws", async () => {
    vi.spyOn(gateway, "authorise").mockRejectedValue(new Error("boom"));
    await expect(placeOrder("o1", widgets)).rejects.toThrow();
  });

  it("never lets stock go negative", async () => {
    const stock = new Inventory(testStorage({ available: -5 }));
    await expect(stock.restock(1)).rejects.toThrow(/negative/);
  });
});
