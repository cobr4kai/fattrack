import { z } from "zod";

export const ConfidenceSchema = z.enum(["low", "medium", "high"]);
export const SexSchema = z.enum(["female", "male", "unspecified"]);
export const PhotoPoseSchema = z.enum(["front", "side", "back"]);
export const SupportedImageMimeTypeSchema = z.enum([
  "image/jpeg",
  "image/png",
  "image/heic",
  "image/heif"
]);

const Base64ImageSchema = z.object({
  pose: PhotoPoseSchema,
  mimeType: SupportedImageMimeTypeSchema,
  base64Data: z.string().min(100),
  width: z.number().int().positive().max(4000).optional(),
  height: z.number().int().positive().max(4000).optional()
});

export const AnalyzeRequestSchema = z.object({
  images: z.object({
    front: Base64ImageSchema.extend({ pose: z.literal("front") }),
    side: Base64ImageSchema.extend({ pose: z.literal("side") }),
    back: Base64ImageSchema.extend({ pose: z.literal("back") })
  }),
  inputs: z.object({
    heightCm: z.number().positive().max(272),
    weightKg: z.number().positive().max(500),
    sex: SexSchema,
    ageYears: z.number().int().positive().max(120).optional(),
    waistCm: z.number().positive().max(250).optional()
  }),
  client: z.object({
    platform: z.literal("ios"),
    appVersion: z.string().min(1).max(32),
    buildNumber: z.string().min(1).max(32),
    locale: z.string().min(2).max(16),
    timezone: z.string().min(1).max(64).optional()
  })
});

export const AnalysisResultSchema = z.object({
  quality_pass: z.boolean(),
  quality_issues: z.array(z.string().min(1).max(160)).max(8),
  body_fat_range_low: z.number().min(2).max(70).nullable(),
  body_fat_range_high: z.number().min(2).max(70).nullable(),
  confidence: ConfidenceSchema,
  explanation_bullets: z.array(z.string().min(1).max(220)).max(4),
  summary: z.string().min(1).max(280),
  limitations: z.string().min(1).max(280),
  recapture_guidance: z.string().min(1).max(280)
});

export const NormalizedAnalysisResultSchema = AnalysisResultSchema.superRefine(
  (value, ctx) => {
    if (!value.quality_pass) {
      if (value.body_fat_range_low !== null || value.body_fat_range_high !== null) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          message: "Failed-quality analyses must not include an estimate."
        });
      }

      if (value.explanation_bullets.length !== 0) {
        ctx.addIssue({
          code: z.ZodIssueCode.custom,
          message: "Failed-quality analyses must not include explanation bullets."
        });
      }

      return;
    }

    if (value.explanation_bullets.length !== 4) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: "Successful analyses must include exactly four explanation bullets."
      });
    }

    if (value.body_fat_range_low === null || value.body_fat_range_high === null) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: "Successful analyses must include an estimate range."
      });
    }

    if (
      value.body_fat_range_low !== null &&
      value.body_fat_range_high !== null &&
      value.body_fat_range_low > value.body_fat_range_high
    ) {
      ctx.addIssue({
        code: z.ZodIssueCode.custom,
        message: "Range low must be less than or equal to range high."
      });
    }
  }
);

export type AnalyzeRequest = z.infer<typeof AnalyzeRequestSchema>;
export type AnalysisResult = z.infer<typeof AnalysisResultSchema>;
export type NormalizedAnalysisResult = z.infer<typeof NormalizedAnalysisResultSchema>;
export type PhotoPose = z.infer<typeof PhotoPoseSchema>;
export type Sex = z.infer<typeof SexSchema>;
export type Confidence = z.infer<typeof ConfidenceSchema>;

export const ANALYSIS_RESPONSE_JSON_SCHEMA = {
  type: "object",
  additionalProperties: false,
  required: [
    "quality_pass",
    "quality_issues",
    "body_fat_range_low",
    "body_fat_range_high",
    "confidence",
    "explanation_bullets",
    "summary",
    "limitations",
    "recapture_guidance"
  ],
  properties: {
    quality_pass: { type: "boolean" },
    quality_issues: {
      type: "array",
      items: { type: "string" },
      maxItems: 8
    },
    body_fat_range_low: {
      anyOf: [{ type: "number", minimum: 2, maximum: 70 }, { type: "null" }]
    },
    body_fat_range_high: {
      anyOf: [{ type: "number", minimum: 2, maximum: 70 }, { type: "null" }]
    },
    confidence: {
      type: "string",
      enum: ["low", "medium", "high"]
    },
    explanation_bullets: {
      type: "array",
      items: {
        type: "string",
        minLength: 1,
        maxLength: 220
      },
      maxItems: 4
    },
    summary: {
      type: "string",
      minLength: 1,
      maxLength: 280
    },
    limitations: {
      type: "string",
      minLength: 1,
      maxLength: 280
    },
    recapture_guidance: {
      type: "string",
      minLength: 1,
      maxLength: 280
    }
  }
} as const;
