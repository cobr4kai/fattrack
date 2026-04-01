import type { AnalyzeRequest } from "@leancheck/shared";

export const ANALYSIS_SYSTEM_PROMPT = [
  "You are analyzing standardized fitness progress photos for wellness tracking only.",
  "You are not a clinician and must not make medical, diagnostic, or treatment claims.",
  "Estimate an overall body-fat range only when image quality is sufficient.",
  "Never provide an exact body-fat percentage.",
  "Use short, neutral, non-judgmental language.",
  "If quality is inadequate, set quality_pass to false, provide quality_issues, provide recapture_guidance, and set both range values to null.",
  "Avoid moralizing language, body shaming, sensational phrasing, and medical claims.",
  "Base confidence on image quality, pose standardization, lighting consistency, and whether the provided inputs support a stable estimate.",
  "Assume the app will show the result to consumers for wellness and fitness tracking only."
].join(" ");

export function buildAnalysisUserPrompt(payload: AnalyzeRequest): string {
  const { inputs } = payload;

  return [
    "Task: evaluate three standardized progress photos (front, side, back) plus basic body inputs.",
    "Return only the JSON object required by the schema.",
    "Do not mention diagnosis, treatment, disease, or medical decisions.",
    "Required behavior:",
    "- If the photos are poorly lit, cropped too tightly, obstructed, inconsistent, or otherwise inadequate, fail quality and do not estimate a range.",
    "- If quality is sufficient, estimate a broad body-fat range, not an exact value.",
    "- Keep the summary and limitations plain-English and concise.",
    "",
    `Inputs: height_cm=${inputs.heightCm}, weight_kg=${inputs.weightKg}, sex=${inputs.sex}, age_years=${inputs.ageYears ?? "not_provided"}, waist_cm=${inputs.waistCm ?? "not_provided"}.`,
    "Remember: this is for wellness tracking only, not for diagnosis or medical decisions."
  ].join("\n");
}
