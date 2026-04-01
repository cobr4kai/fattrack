import { AnalyzeRequestSchema } from "@leancheck/shared";
import { describe, expect, it } from "vitest";

const validBase64 = Buffer.from("sample-image-data").toString("base64").repeat(12);

describe("AnalyzeRequestSchema", () => {
  it("accepts a fully populated request", () => {
    const parsed = AnalyzeRequestSchema.parse({
      images: {
        front: { pose: "front", mimeType: "image/jpeg", base64Data: validBase64 },
        side: { pose: "side", mimeType: "image/jpeg", base64Data: validBase64 },
        back: { pose: "back", mimeType: "image/jpeg", base64Data: validBase64 }
      },
      inputs: {
        heightCm: 177,
        weightKg: 82,
        sex: "male",
        ageYears: 33,
        waistCm: 86
      },
      client: {
        platform: "ios",
        appVersion: "1.0",
        buildNumber: "1",
        locale: "en-US",
        timezone: "America/Los_Angeles"
      }
    });

    expect(parsed.inputs.heightCm).toBe(177);
  });

  it("rejects unsupported platforms", () => {
    expect(() =>
      AnalyzeRequestSchema.parse({
        images: {
          front: { pose: "front", mimeType: "image/jpeg", base64Data: validBase64 },
          side: { pose: "side", mimeType: "image/jpeg", base64Data: validBase64 },
          back: { pose: "back", mimeType: "image/jpeg", base64Data: validBase64 }
        },
        inputs: {
          heightCm: 177,
          weightKg: 82,
          sex: "male"
        },
        client: {
          platform: "web",
          appVersion: "1.0",
          buildNumber: "1",
          locale: "en-US"
        }
      })
    ).toThrow();
  });
});

