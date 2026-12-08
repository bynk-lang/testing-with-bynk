import { beforeEach, describe, expect, it } from "vitest";
import { Inventory } from "../src/inventory";
import { testStorage } from "./support";

describe("Inventory", () => {
  let stock: Inventory;

  beforeEach(() => {
    stock = new Inventory(testStorage());
  });

  describe("reserve", () => {
    it("holds stock for its order", async () => {
      await stock.restock(10);
      const held = await stock.reserve("o1", 3);
      expect(held).toMatchObject({ ok: true });
      expect(await stock.level()).toBe(7);
      expect(await stock.held()).toBe(3);
    });

    it("refuses more than is available", async () => {
      await stock.restock(2);
      const held = await stock.reserve("o1", 3);
      expect(held).toEqual({ err: "insufficient" });
      expect(await stock.level()).toBeGreaterThanOrEqual(0);
    });
  });
});
