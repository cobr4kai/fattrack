import cors from "@fastify/cors";
import rateLimit from "@fastify/rate-limit";
import Fastify from "fastify";
import { ZodError } from "zod";
import { env } from "./config.js";
import { AppError } from "./lib/errors.js";
import { registerAppAttestRoutes } from "./routes/app-attest.js";
import { registerAnalyzeRoute } from "./routes/analyze.js";
import { registerHealthRoute } from "./routes/health.js";
import { AppAttestStore } from "./services/app-attest-store.js";
import { AnalysisOrchestrator } from "./services/analysis-orchestrator.js";

export async function buildApp() {
  const estimatedUploadBodyLimit = Math.ceil((env.MAX_IMAGE_BYTES * 4) / 3) * 3 + 1_000_000;

  const app = Fastify({
    trustProxy: env.TRUST_PROXY,
    bodyLimit: estimatedUploadBodyLimit,
    disableRequestLogging: true,
    logger: {
      level: env.NODE_ENV === "production" ? "info" : "debug",
      redact: ["req.headers.authorization"]
    }
  });

  await app.register(rateLimit, {
    max: env.API_RATE_LIMIT_MAX,
    timeWindow: `${env.API_RATE_LIMIT_WINDOW_MINUTES} minutes`
  });

  await app.register(cors, {
    origin: env.ALLOWED_ORIGIN?.trim() ? env.ALLOWED_ORIGIN : false
  });

  const orchestrator = new AnalysisOrchestrator();
  const appAttestStore = new AppAttestStore(
    env.APP_ATTEST_CHALLENGE_TTL_SECONDS,
    env.APP_ATTEST_STATE_FILE
  );

  await registerHealthRoute(app);
  await registerAppAttestRoutes(app, appAttestStore);
  await registerAnalyzeRoute(app, orchestrator, appAttestStore);

  app.setErrorHandler((error, request, reply) => {
    request.log.error(
      {
        requestId: request.id,
        errorType: error instanceof Error ? error.name : "UnknownError",
        statusCode: error instanceof AppError ? error.statusCode : 500
      },
      "request failed"
    );

    if (error instanceof AppError) {
      return reply.code(error.statusCode).send({
        error: error.message
      });
    }

    if (error instanceof ZodError) {
      return reply.code(400).send({
        error: error.issues.map((issue) => issue.message).join("; ")
      });
    }

    return reply.code(500).send({
      error: "Unexpected server error."
    });
  });

  return app;
}
