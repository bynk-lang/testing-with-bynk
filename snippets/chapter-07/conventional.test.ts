import { beforeEach, describe, expect, it, vi } from "vitest";
import { authorise } from "../src/payments";
import * as gateway from "../src/gateway";

// test/fakes/gateway.ts, for the tests that want a processor that behaves
// like one, kept beside the mocks:
//
// export class FakeGateway {
//   private ids = new Map<string, string>();
//   private next = 1;
//   async authorise(reference: string, cents: number) {
//     if (cents > 100_000) return { ok: false, error: "declined" } as const;
//     // A replay of a reference gets the authorisation it got the first time.
//     let id = this.ids.get(reference);
//     if (id === undefined) {
//       id = `auth_${this.next++}`;
//       this.ids.set(reference, id);
//     }
//     return { ok: true, value: id } as const;
//   }
// }

// The module that talks to the processor, replaced by path for every test in
// the file. Whatever `src/payments.ts` imports from "../src/gateway" is now a
// `vi.fn()` that returns undefined until a test says otherwise.
vi.mock("../src/gateway");

beforeEach(() => {
  vi.mocked(gateway.authorise).mockReset();
  process.env.PAYMENTS_PROCESSOR = "";
});

describe("authorise", () => {
  it("returns the processor's id", async () => {
    vi.mocked(gateway.authorise).mockResolvedValue({ ok: true, value: "auth_123" });
    expect(await authorise("o1", 2500)).toEqual({ ok: true, value: "auth_123" });
  });

  it("can be retried after an outage", async () => {
    vi.mocked(gateway.authorise)
      .mockResolvedValueOnce({ ok: false, error: "unavailable" })
      .mockResolvedValueOnce({ ok: true, value: "auth_2" });
    expect(await authorise("o1", 2500)).toEqual({ ok: false, error: "unavailable" });
    expect(await authorise("o1", 2500)).toEqual({ ok: true, value: "auth_2" });
  });
});
