import {
  ANALYSIS_RESPONSE_JSON_SCHEMA,
  type AnalyzeRequest,
  type NormalizedAnalysisResult
} from "@leancheck/shared";
import OpenAI from "openai";
import { env } from "../config.js";
import { UpstreamServiceError } from "../lib/errors.js";
import { ANALYSIS_SYSTEM_PROMPT, buildAnalysisUserPrompt } from "../prompts/analysis-prompt.js";
import { toDataUrl } from "../utils/data-url.js";
import { withRetries } from "../utils/retry.js";
import { normalizeAnalysisResult } from "./normalize-analysis.js";

export class OpenAIAnalysisService {
  private readonly client: OpenAI;

  constructor() {
    this.client = new OpenAI({
      apiKey: env.OPENAI_API_KEY
    });
  }

  async analyze(payload: AnalyzeRequest, signal?: AbortSignal): Promise<NormalizedAnalysisResult> {
    const response = await withRetries(
      () => this.createAnalysisResponse(payload, signal),
      {
        retries: 2,
        shouldRetry: (error) => shouldRetryOpenAIError(error, signal),
        signal
      }
    );

    if (!response.output_text) {
      throw new UpstreamServiceError("OpenAI returned an empty response.");
    }

    let parsed: unknown;

    try {
      parsed = JSON.parse(response.output_text);
    } catch {
      throw new UpstreamServiceError("OpenAI returned malformed JSON.");
    }

    return normalizeAnalysisResult(parsed);
  }

  private async createAnalysisResponse(
    payload: AnalyzeRequest,
    signal?: AbortSignal
  ) {
    const controller = new AbortController();
    const forwardAbort = () => {
      controller.abort(signal?.reason ?? new DOMException("The request was cancelled.", "AbortError"));
    };
    const timeoutID = setTimeout(() => {
      controller.abort(new DOMException("The upstream request timed out.", "TimeoutError"));
    }, env.OPENAI_TIMEOUT_MS);

    signal?.addEventListener("abort", forwardAbort, { once: true });

    try {
      if (signal?.aborted) {
        forwardAbort();
      }

      return await this.client.responses.create(
        {
          model: env.OPENAI_MODEL,
          store: false,
          max_output_tokens: 400,
          reasoning: {
            effort: "medium"
          },
          input: [
            {
              role: "system",
              content: [
                {
                  type: "input_text",
                  text: ANALYSIS_SYSTEM_PROMPT
                }
              ]
            },
            {
              role: "user",
              content: [
                {
                  type: "input_text",
                  text: buildAnalysisUserPrompt(payload)
                },
                {
                  type: "input_image",
                  image_url: toDataUrl(payload.images.front, env.MAX_IMAGE_BYTES),
                  detail: "auto"
                },
                {
                  type: "input_image",
                  image_url: toDataUrl(payload.images.side, env.MAX_IMAGE_BYTES),
                  detail: "auto"
                },
                {
                  type: "input_image",
                  image_url: toDataUrl(payload.images.back, env.MAX_IMAGE_BYTES),
                  detail: "auto"
                }
              ]
            }
          ],
          text: {
            format: {
              type: "json_schema",
              name: "leancheck_analysis",
              schema: ANALYSIS_RESPONSE_JSON_SCHEMA,
              strict: true
            }
          }
        },
        {
          signal: controller.signal
        }
      );
    } finally {
      clearTimeout(timeoutID);
      signal?.removeEventListener("abort", forwardAbort);
    }
  }
}

function shouldRetryOpenAIError(error: unknown, signal?: AbortSignal): boolean {
  const candidate = error as {
    status?: number;
    name?: string;
    code?: string;
  };

  if (signal?.aborted || candidate?.name === "AbortError") {
    return false;
  }

  if (candidate?.name === "TimeoutError" || candidate?.code === "ETIMEDOUT") {
    return true;
  }

  return candidate?.status === 408 || candidate?.status === 429 || (candidate?.status ?? 0) >= 500;
}
