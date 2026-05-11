import { NormalizedAnalysisResultSchema } from "@leancheck/shared";
import { describe, expect, it } from "vitest";
import { UpstreamServiceError } from "../src/lib/errors.js";
import { normalizeAnalysisResult } from "../src/services/normalize-analysis.js";

describe("normalizeAnalysisResult", () => {
  it("sorts range bounds and rounds them for quality-pass responses", () => {
    const result = normalizeAnalysisResult({
      quality_pass: true,
      quality_issues: [],
      body_fat_range_low: 24.94,
      body_fat_range_high: 21.12,
      confidence: "medium",
      explanation_bullets: [
        "This check-in lands in the low-twenties range.",
        "The current photos read slightly leaner than earlier entries.",
        "Small week-to-week swings are less important than the direction over time.",
        "Keeping your setup consistent will make future comparisons easier to read."
      ],
      summary: " Balanced estimate. ",
      limitations: " Lighting and clothing can shift the estimate. ",
      recapture_guidance: "Keep the same distance next time."
    });

    expect(result.body_fat_range_low).toBe(21.1);
    expect(result.body_fat_range_high).toBe(24.9);
    expect(result.summary).toBe("Balanced estimate.");
    expect(result.explanation_bullets).toHaveLength(4);
  });

  it("removes range values when quality fails", () => {
    const result = normalizeAnalysisResult({
      quality_pass: false,
      quality_issues: [" low light ", "cropped frame"],
      body_fat_range_low: 22,
      body_fat_range_high: 26,
      confidence: "high",
      explanation_bullets: [
        "Should be ignored."
      ],
      summary: "Need clearer images.",
      limitations: "The current photos are not standardized enough.",
      recapture_guidance: "Use even lighting and include full torso."
    });

    expect(result.body_fat_range_low).toBeNull();
    expect(result.body_fat_range_high).toBeNull();
    expect(result.confidence).toBe("low");
    expect(result.explanation_bullets).toEqual([]);
    expect(result.quality_issues).toEqual(["low light", "cropped frame"]);
  });

  it("throws when a successful response is missing range values", () => {
    expect(() =>
      normalizeAnalysisResult({
        quality_pass: true,
        quality_issues: [],
        body_fat_range_low: null,
        body_fat_range_high: null,
        confidence: "medium",
        explanation_bullets: [
          "One",
          "Two",
          "Three",
          "Four"
        ],
        summary: "Need better inputs.",
        limitations: "Missing values.",
        recapture_guidance: "Retake."
      })
    ).toThrow(UpstreamServiceError);
  });

  it("throws an upstream error when OpenAI returns an invalid schema", () => {
    expect(() =>
      normalizeAnalysisResult({
        quality_pass: true,
        quality_issues: [],
        body_fat_range_low: 18,
        body_fat_range_high: 22,
        confidence: "definitely",
        explanation_bullets: [
          "One",
          "Two",
          "Three",
          "Four"
        ],
        summary: "Summary",
        limitations: "Limitations",
        recapture_guidance: "Guidance"
      })
    ).toThrow(UpstreamServiceError);
  });

  it("throws when a successful response does not include exactly four explanation bullets", () => {
    expect(() =>
      normalizeAnalysisResult({
        quality_pass: true,
        quality_issues: [],
        body_fat_range_low: 18,
        body_fat_range_high: 22,
        confidence: "medium",
        explanation_bullets: ["One", "Two", "Three"],
        summary: "Summary",
        limitations: "Limitations",
        recapture_guidance: "Guidance"
      })
    ).toThrow(UpstreamServiceError);
  });

  it("keeps the normalized shared contract aligned with quality and bullet rules", () => {
    expect(
      NormalizedAnalysisResultSchema.safeParse({
        quality_pass: true,
        quality_issues: [],
        body_fat_range_low: 18,
        body_fat_range_high: 22,
        confidence: "medium",
        explanation_bullets: ["One", "Two", "Three", "Four"],
        summary: "Summary",
        limitations: "Limitations",
        recapture_guidance: "Guidance"
      }).success
    ).toBe(true);

    expect(
      NormalizedAnalysisResultSchema.safeParse({
        quality_pass: false,
        quality_issues: ["low light"],
        body_fat_range_low: null,
        body_fat_range_high: null,
        confidence: "low",
        explanation_bullets: [],
        summary: "Summary",
        limitations: "Limitations",
        recapture_guidance: "Guidance"
      }).success
    ).toBe(true);

    expect(
      NormalizedAnalysisResultSchema.safeParse({
        quality_pass: false,
        quality_issues: ["low light"],
        body_fat_range_low: null,
        body_fat_range_high: null,
        confidence: "low",
        explanation_bullets: ["Should not be present"],
        summary: "Summary",
        limitations: "Limitations",
        recapture_guidance: "Guidance"
      }).success
    ).toBe(false);
  });
});
