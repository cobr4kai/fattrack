import { describe, expect, it } from "vitest";
import { AppAttestStore } from "../src/services/app-attest-store.js";

describe("AppAttestStore", () => {
  it("consumes a challenge only once", () => {
    const store = new AppAttestStore(300, "./tmp/app-attest-store.test.json");
    const challenge = store.issueChallenge();

    expect(store.consumeChallenge(challenge)).toBe(true);
    expect(store.consumeChallenge(challenge)).toBe(false);
  });
});
