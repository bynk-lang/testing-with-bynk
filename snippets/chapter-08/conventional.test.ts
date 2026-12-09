import { beforeEach, describe, expect, it, vi } from "vitest";
import { placeOrder } from "../src/orders";

// Hand-made spies for the two services the handler calls, passed in so the
// test can see every call.
const stock = {
  reserve: vi.fn(async () => ({ ok: true })),
  commit: vi.fn(async () => ({ ok: true })),
  release: vi.fn(async () => 10),
};
const pay = { authorise: vi.fn(async () => ({ ok: true, value: "auth_1" })) };
const log = { error: vi.fn(), info: vi.fn() };

beforeEach(() => vi.clearAllMocks());

const widgets = { sku: "WDG-0001", qty: 3, cents: 2500 };

describe("placeOrder", () => {
  it("reserves the stock, charges the total, then commits", async () => {
    await placeOrder({ stock, pay, log }, "o1", widgets, "alice");
    expect(pay.authorise).toHaveBeenCalledOnce();
    expect(pay.authorise).toHaveBeenCalledWith("o1", 7500);
    const [reserved] = stock.reserve.mock.invocationCallOrder;
    const [charged] = pay.authorise.mock.invocationCallOrder;
    const [committed] = stock.commit.mock.invocationCallOrder;
    expect(reserved).toBeLessThan(charged);
    expect(charged).toBeLessThan(committed);
    expect(stock.release).not.toHaveBeenCalled();
  });

  it("releases the stock when the card is declined", async () => {
    pay.authorise.mockResolvedValueOnce({ ok: false, error: "declined" });
    await placeOrder({ stock, pay, log }, "o2", widgets, "alice");
    expect(stock.release).toHaveBeenCalledTimes(1);
    expect(stock.commit).not.toHaveBeenCalled();
  });
});
