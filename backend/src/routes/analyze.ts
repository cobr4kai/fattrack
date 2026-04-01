import { AnalyzeRequestSchema } from "@leancheck/shared";
import type { FastifyInstance } from "fastify";
import { ZodError } from "zod";
import { verifyAssertion } from "node-app-attest";
import { env } from "../config.js";
import { BadRequestError, ForbiddenError } from "../lib/errors.js";
import { AppAttestStore } from "../services/app-attest-store.js";
import type { AnalysisOrchestrator } from "../services/analysis-orchestrator.js";
import {
  canonicalizeAnalyzeRequestData,
  verifyAnalyzeProofOfWork
} from "../utils/request-proof.js";

export async function registerAnalyzeRoute(
  app: FastifyInstance,
  orchestrator: AnalysisOrchestrator,
  appAttestStore: AppAttestStore
): Promise<void> {
  app.post("/v1/analyze", async (request, reply) => {
    const abortController = new AbortController();
    const abortForDisconnect = () => {
      if (!reply.sent && !abortController.signal.aborted) {
        abortController.abort(new DOMException("The client disconnected.", "AbortError"));
      }
    };

    request.raw.once("aborted", abortForDisconnect);
    reply.raw.once("close", abortForDisconnect);

    try {
      const payload = AnalyzeRequestSchema.parse(request.body);
      verifyTrustedClientHeaders(request.headers, payload, appAttestStore);
      const result = await orchestrator.analyze(payload, abortController.signal);
      return reply.code(200).send(result);
    } catch (error) {
      if (abortController.signal.aborted) {
        request.log.info({ requestId: request.id }, "analysis request cancelled");

        if (!reply.sent && !reply.raw.destroyed) {
          return reply.code(499).send({
            error: "Request cancelled."
          });
        }

        return reply;
      }

      if (error instanceof ZodError) {
        throw new BadRequestError(error.issues.map((issue) => issue.message).join("; "));
      }

      throw error;
    } finally {
      request.raw.off("aborted", abortForDisconnect);
      reply.raw.off("close", abortForDisconnect);
    }
  });
}

function verifyTrustedClientHeaders(
  headers: Record<string, string | string[] | undefined>,
  payload: Parameters<typeof verifyAnalyzeProofOfWork>[0]["payload"],
  appAttestStore: AppAttestStore
) {
  verifyAppAttestHeaders(headers, payload, appAttestStore);

  if (env.POW_DIFFICULTY_BITS <= 0) {
    return;
  }

  const timestampHeader = headers["x-leancheck-timestamp"];
  const nonceHeader = headers["x-leancheck-nonce"];
  const proofHeader = headers["x-leancheck-proof"];
  const timestamp = Array.isArray(timestampHeader) ? timestampHeader[0] : timestampHeader;
  const nonce = Array.isArray(nonceHeader) ? nonceHeader[0] : nonceHeader;
  const proof = Array.isArray(proofHeader) ? proofHeader[0] : proofHeader;

  if (!timestamp || !nonce || !proof) {
    throw new ForbiddenError("Missing required request proof.");
  }

  const timestampSeconds = Number(timestamp);
  if (!Number.isFinite(timestampSeconds)) {
    throw new BadRequestError("Invalid request timestamp.");
  }

  const currentTimestampSeconds = Math.floor(Date.now() / 1000);
  if (Math.abs(currentTimestampSeconds - timestampSeconds) > env.REQUEST_TOLERANCE_SECONDS) {
    throw new ForbiddenError("Expired request proof.");
  }

  const isValid = verifyAnalyzeProofOfWork({
    payload,
    timestamp,
    nonce,
    proof,
    difficultyBits: env.POW_DIFFICULTY_BITS
  });

  if (!isValid) {
    throw new ForbiddenError("Invalid request proof.");
  }
}

function verifyAppAttestHeaders(
  headers: Record<string, string | string[] | undefined>,
  payload: Parameters<typeof verifyAnalyzeProofOfWork>[0]["payload"],
  appAttestStore: AppAttestStore
) {
  if (!env.APP_ATTEST_REQUIRED) {
    return;
  }

  const keyIdHeader = headers["x-leancheck-app-attest-key-id"];
  const challengeHeader = headers["x-leancheck-app-attest-challenge"];
  const assertionHeader = headers["x-leancheck-app-attest-assertion"];
  const keyId = Array.isArray(keyIdHeader) ? keyIdHeader[0] : keyIdHeader;
  const challenge = Array.isArray(challengeHeader) ? challengeHeader[0] : challengeHeader;
  const assertion = Array.isArray(assertionHeader) ? assertionHeader[0] : assertionHeader;

  if (!keyId || !challenge || !assertion) {
    throw new ForbiddenError("Missing required App Attest headers.");
  }

  if (!appAttestStore.consumeChallenge(challenge)) {
    throw new ForbiddenError("Invalid or expired App Attest challenge.");
  }

  const attestation = appAttestStore.findAttestation(keyId);
  if (!attestation) {
    throw new ForbiddenError("Unknown App Attest key.");
  }

  try {
    const payloadBuffer = Buffer.concat([
      Buffer.from(challenge, "utf8"),
      Buffer.from(".", "utf8"),
      canonicalizeAnalyzeRequestData(payload)
    ]);

    const result = verifyAssertion({
      assertion: Buffer.from(assertion, "base64"),
      payload: payloadBuffer,
      publicKey: attestation.publicKey,
      bundleIdentifier: env.APP_BUNDLE_IDENTIFIER,
      teamIdentifier: env.APPLE_TEAM_IDENTIFIER,
      signCount: attestation.signCount
    });

    appAttestStore.updateSignCount(keyId, Number(result.signCount));
  } catch (error) {
    throw new ForbiddenError(
      error instanceof Error ? error.message : "Invalid App Attest assertion."
    );
  }
}
