import { describe, expect, it } from "vitest";
import { fakeCharge } from "../src/payments";

// src/payments.ts
//
// export function fakeCharge(reference: string, cents: number) {
//   if (cents <= 0) throw new RangeError("a charge must be positive");
//   const result = cents > 100_000 ? err("declined") : ok(`fake_${reference}`);
//   if (process.env.NODE_ENV !== "production") {
//     console.assert(!result.ok || cents <= 100_000, "approved over the limit");
//   }
//   return result;
// }

describe("fakeCharge", () => {
  it("approves up to the limit", () => {
    expect(fakeCharge("o1", 100_000)).toEqual({ ok: true, value: "fake_o1" });
  });

  it("declines over the limit", () => {
    expect(fakeCharge("o1", 100_001)).toEqual({ ok: false, error: "declined" });
  });

  it("refuses a charge of nothing", () => {
    expect(() => fakeCharge("o1", 0)).toThrow(RangeError);
  });
});
