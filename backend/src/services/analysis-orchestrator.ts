import type { AnalyzeRequest, NormalizedAnalysisResult } from "@leancheck/shared";
import { OpenAIAnalysisService } from "./openai-analysis.js";

export class AnalysisOrchestrator {
  constructor(private readonly service = new OpenAIAnalysisService()) {}

  async analyze(payload: AnalyzeRequest, signal?: AbortSignal): Promise<NormalizedAnalysisResult> {
    return this.service.analyze(payload, signal);
  }
}
