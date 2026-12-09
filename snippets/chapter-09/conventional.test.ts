import { afterEach, beforeEach, describe, expect, it, vi } from "vitest";
import { authorise } from "../src/payments";
import * as gateway from "../src/gateway";
import { releaseStale, reserve, restock } from "../src/inventory";

vi.mock("../src/gateway");

beforeEach(() => {
  vi.useFakeTimers();
  vi.setSystemTime(0);
});
afterEach(() => vi.useRealTimers());

describe("holds", () => {
  it("releases the holds made before the cutoff", async () => {
    await restock("TST-0008", 10);
    vi.setSystemTime(1_000);
    await reserve("TST-0008", "old", 2);
    vi.setSystemTime(5_000);
    await reserve("TST-0008", "new", 3);
    expect(await releaseStale("TST-0008", 3_000)).toBe(2);
  });
});

describe("authorise", () => {
  it("gives up on a processor that never answers", async () => {
    vi.mocked(gateway.authorise).mockReturnValue(new Promise(() => {}));
    const pending = authorise("o1", 2500);
    // Nothing moves until the test moves it, and moving it too early or too
    // little leaves `pending` waiting until vitest's own timeout fails the test.
    await vi.advanceTimersByTimeAsync(10_000);
    expect(await pending).toEqual({ ok: false, error: "unavailable" });
  });
});
