import dotenv from "dotenv";
import { z } from "zod";

dotenv.config({ quiet: true });

const RawEnvSchema = z.object({
  NODE_ENV: z.enum(["development", "test", "production"]).default("development"),
  PORT: z.coerce.number().int().positive().default(8080),
  HOST: z.string().min(1).default("0.0.0.0"),
  OPENAI_API_KEY: z.string().min(1),
  OPENAI_MODEL: z.string().min(1).default("gpt-5.4"),
  OPENAI_TIMEOUT_MS: z.coerce.number().int().positive().default(25_000),
  API_RATE_LIMIT_MAX: z.coerce.number().int().positive().default(30),
  API_RATE_LIMIT_WINDOW_MINUTES: z.coerce.number().int().positive().default(60),
  MAX_IMAGE_BYTES: z.coerce.number().int().positive().default(2_000_000),
  POW_DIFFICULTY_BITS: z.coerce.number().int().min(0).max(24).default(16),
  REQUEST_TOLERANCE_SECONDS: z.coerce.number().int().positive().default(300),
  APP_ATTEST_REQUIRED: z.enum(["true", "false"]).optional(),
  APP_ATTEST_CHALLENGE_TTL_SECONDS: z.coerce.number().int().positive().default(300),
  APP_ATTEST_ALLOW_DEVELOPMENT_ENVIRONMENT: z.enum(["true", "false"]).optional(),
  APP_BUNDLE_IDENTIFIER: z.string().min(1).default("app.leancheck.ios"),
  APPLE_TEAM_IDENTIFIER: z.string().optional(),
  APP_ATTEST_STATE_FILE: z.string().min(1).default("./data/app-attest-state.json"),
  TRUST_PROXY: z.enum(["true", "false"]).optional(),
  ALLOWED_ORIGIN: z.string().optional()
}).transform((value) => ({
  ...value,
  APP_ATTEST_REQUIRED:
    value.APP_ATTEST_REQUIRED ? value.APP_ATTEST_REQUIRED === "true" : value.NODE_ENV === "production",
  APP_ATTEST_ALLOW_DEVELOPMENT_ENVIRONMENT:
    value.APP_ATTEST_ALLOW_DEVELOPMENT_ENVIRONMENT === "true",
  APPLE_TEAM_IDENTIFIER: value.APPLE_TEAM_IDENTIFIER?.trim() || undefined,
  TRUST_PROXY: value.TRUST_PROXY === "true"
}));

const parsedEnv = RawEnvSchema.parse(process.env);

if (parsedEnv.APP_ATTEST_REQUIRED && !parsedEnv.APPLE_TEAM_IDENTIFIER) {
  throw new Error("APPLE_TEAM_IDENTIFIER is required when APP_ATTEST_REQUIRED is enabled.");
}

export const env = parsedEnv;
