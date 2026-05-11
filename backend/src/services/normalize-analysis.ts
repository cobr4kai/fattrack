import {
  AnalysisResultSchema,
  type AnalysisResult,
  type NormalizedAnalysisResult
} from "@leancheck/shared";
import { ZodError } from "zod";
import { UpstreamServiceError } from "../lib/errors.js";

export function normalizeAnalysisResult(input: unknown): NormalizedAnalysisResult {
  let parsed: AnalysisResult;

  try {
    parsed = AnalysisResultSchema.parse(input);
  } catch (error) {
    if (error instanceof ZodError) {
      throw new UpstreamServiceError("OpenAI returned data that did not match the analysis schema.");
    }

    throw error;
  }

  const summary = parsed.summary.trim();
  const limitations = parsed.limitations.trim();
  const recaptureGuidance = parsed.recapture_guidance.trim();
  const qualityIssues = parsed.quality_issues.map((issue) => issue.trim()).filter(Boolean);
  const explanationBullets = parsed.explanation_bullets.map((bullet) => bullet.trim()).filter(Boolean);

  if (!parsed.quality_pass) {
    return {
      ...parsed,
      quality_issues: qualityIssues,
      body_fat_range_low: null,
      body_fat_range_high: null,
      confidence: "low",
      explanation_bullets: [],
      summary,
      limitations,
      recapture_guidance: recaptureGuidance
    };
  }

  const low = parsed.body_fat_range_low;
  const high = parsed.body_fat_range_high;

  if (low === null || high === null) {
    throw new UpstreamServiceError(
      "OpenAI returned a successful analysis without both range bounds."
    );
  }

  if (explanationBullets.length !== 4) {
    throw new UpstreamServiceError(
      "OpenAI returned a successful analysis without exactly four explanation bullets."
    );
  }

  const normalizedLow = Math.round(Math.min(low, high) * 10) / 10;
  const normalizedHigh = Math.round(Math.max(low, high) * 10) / 10;

  return {
    ...parsed,
    quality_issues: qualityIssues,
    explanation_bullets: explanationBullets,
    body_fat_range_low: normalizedLow,
    body_fat_range_high: normalizedHigh,
    summary,
    limitations,
    recapture_guidance: recaptureGuidance
  };
}
