import { createHash } from "node:crypto";
import { describe, expect, it } from "vitest";
import type { AnalyzeRequest } from "@leancheck/shared";
import { verifyAnalyzeProofOfWork } from "../src/utils/request-proof.js";

const payload: AnalyzeRequest = {
  images: {
    front: {
      pose: "front",
      mimeType: "image/jpeg",
      base64Data: "a".repeat(120),
      width: 1200,
      height: 1600
    },
    side: {
      pose: "side",
      mimeType: "image/jpeg",
      base64Data: "b".repeat(120),
      width: 1200,
      height: 1600
    },
    back: {
      pose: "back",
      mimeType: "image/jpeg",
      base64Data: "c".repeat(120),
      width: 1200,
      height: 1600
    }
  },
  inputs: {
    heightCm: 182,
    weightKg: 81,
    sex: "male",
    ageYears: 33,
    waistCm: 84
  },
  client: {
    platform: "ios",
    appVersion: "1.0",
    buildNumber: "1",
    locale: "en_US",
    timezone: "America/Los_Angeles"
  }
};

describe("verifyAnalyzeProofOfWork", () => {
  it("accepts a valid proof", () => {
    const timestamp = "1712345678";
    const difficultyBits = 12;
    let nonce = 0;
    let proof = "";

    while (true) {
      proof = createHash("sha256")
        .update(`${timestamp}.${nonce}.${JSON.stringify(payload)}`)
        .digest("hex");

      if (proof.startsWith("000")) {
        break;
      }

      nonce += 1;
    }

    expect(
      verifyAnalyzeProofOfWork({
        payload,
        timestamp,
        nonce: String(nonce),
        proof,
        difficultyBits
      })
    ).toBe(true);
  });

  it("rejects an invalid proof", () => {
    expect(
      verifyAnalyzeProofOfWork({
        payload,
        timestamp: "1712345678",
        nonce: "42",
        proof: "deadbeef",
        difficultyBits: 12
      })
    ).toBe(false);
  });
});
