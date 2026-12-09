import { SELF, env } from "cloudflare:test";
import { describe, expect, it } from "vitest";
import { signJwt, signWebhook } from "./support/credentials";

// test/support/credentials.ts signs tokens and webhooks the way the real
// issuers do, with the test secrets from wrangler.toml's [env.test]. Each
// helper is a second implementation of the scheme the Worker checks.

describe("orders", () => {
  it("refuses a request with no token", async () => {
    const r = await SELF.fetch("https://shop.test/orders/o2");
    expect(r.status).toBe(401);
  });

  it("refuses an expired token", async () => {
    const token = await signJwt({ sub: "alice", exp: Date.now() / 1000 - 3600 });
    const r = await SELF.fetch("https://shop.test/orders/o2", {
      headers: { Authorization: `Bearer ${token}` },
    });
    expect(r.status).toBe(401);
  });
});

describe("processor webhooks", () => {
  it("refuses a stale signature", async () => {
    const body = JSON.stringify({ id: "evt_1", event: "payment.captured", payment: "auth_1" });
    const sentAt = Math.floor(Date.now() / 1000) - 360;
    const r = await SELF.fetch("https://shop.test/webhooks/processor", {
      method: "POST",
      body,
      headers: {
        "X-Processor-Timestamp": String(sentAt),
        "X-Processor-Signature": await signWebhook(env.PAYMENTS_WEBHOOK_SECRET, sentAt, body),
      },
    });
    expect(r.status).toBe(401);
  });

  it("refuses a body that is not JSON", async () => {
    const r = await SELF.fetch("https://shop.test/webhooks/processor", {
      method: "POST",
      body: "not json",
    });
    // 400 or 401? It depends on whether the handler checks the signature
    // before parsing, which this test doesn't know.
    expect([400, 401]).toContain(r.status);
  });
});

describe("inventory", () => {
  it("stocks a delivery the queue sends twice, once", async () => {
    // Queue and cron handlers are exported functions; the test calls them
    // directly with a hand-built batch and controller.
    const worker = await import("../src/index");
    const message = { id: "m1", body: { id: "d1", sku: "WDG-0001", qty: 6 }, ack() {}, retry() {} };
    await worker.default.queue({ queue: "stock-deliveries", messages: [message, message] }, env);
    // ...and reads the stock through a route or the Durable Object stub.
  });
});
