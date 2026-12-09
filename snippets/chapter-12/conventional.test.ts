import {
  SELF,
  createExecutionContext,
  createMessageBatch,
  env,
  getQueueResult,
} from "cloudflare:test";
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
    const body = "not json";
    const sentAt = Math.floor(Date.now() / 1000);
    const r = await SELF.fetch("https://shop.test/webhooks/processor", {
      method: "POST",
      body,
      headers: {
        "X-Processor-Timestamp": String(sentAt),
        "X-Processor-Signature": await signWebhook(env.PAYMENTS_WEBHOOK_SECRET, sentAt, body),
      },
    });
    expect(r.status).toBe(400);
  });
});

describe("inventory", () => {
  it("stocks a delivery the queue sends twice, once", async () => {
    // The pool's helpers build the batch and the context; the test imports the
    // Worker and calls its queue handler with them.
    const worker = (await import("../src/index")).default;
    const delivery = { id: "d1", sku: "WDG-0001", qty: 6 };
    const batch = createMessageBatch("stock-deliveries", [
      { id: "m1", timestamp: new Date(), attempts: 1, body: delivery },
      { id: "m2", timestamp: new Date(), attempts: 1, body: delivery },
    ]);
    const ctx = createExecutionContext();
    await worker.queue(batch, env, ctx);
    const result = await getQueueResult(batch, ctx);
    expect(result.explicitAcks).toEqual(["m1", "m2"]);

    // Inventory has no route; the test reads the Durable Object over RPC.
    const stub = env.INVENTORY.get(env.INVENTORY.idFromName("WDG-0001"));
    expect(await stub.level()).toBe(6);
  });
});
