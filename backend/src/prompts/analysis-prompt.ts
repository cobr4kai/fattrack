import type { AnalyzeRequest } from "@leancheck/shared";

export const ANALYSIS_SYSTEM_PROMPT = [
  "You are analyzing standardized fitness progress photos for wellness tracking only.",
  "You are not a clinician and must not make medical, diagnostic, or treatment claims.",
  "Estimate an overall body-fat range only when image quality is sufficient.",
  "Never provide an exact body-fat percentage.",
  "Use short, neutral, non-judgmental language.",
  "For quality-pass responses, provide exactly four explanation_bullets that explain the most recent estimated range in plain English.",
  "Write the explanation_bullets as plain bullet sentences with no mini-headings or labels.",
  "Ground the explanation_bullets in visible body-shape cues from the photos, especially the waist, midsection, torso taper, side profile, or overall outline.",
  "Use the supporting inputs only as broad relative context and never quote exact input values or repeat raw measurements.",
  "Do not compare against prior check-ins, mention trends, or dedicate a full bullet to confidence alone.",
  "Avoid generic caution-heavy filler; make the bullets feel like an interpretation of this specific take.",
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
    "- If quality is sufficient, return exactly four explanation_bullets.",
    "- explanation_bullets should cover: visible waist or midsection cues, another visible proportion cue, how the supporting inputs broadly fit the visual read, and how to interpret the displayed range for this take only.",
    "- explanation_bullets must not mention prior check-ins, trends, or raw measurement values.",
    "- explanation_bullets should sound direct and explanatory rather than overly cautious.",
    "- Keep the summary and limitations plain-English and concise.",
    "- If quality fails, return explanation_bullets as an empty array.",
    "",
    `Inputs: height_cm=${inputs.heightCm}, weight_kg=${inputs.weightKg}, sex=${inputs.sex}, age_years=${inputs.ageYears ?? "not_provided"}, waist_cm=${inputs.waistCm ?? "not_provided"}.`,
    "Remember: this is for wellness tracking only, not for diagnosis or medical decisions."
  ].join("\n");
}
