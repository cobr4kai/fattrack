import type { FastifyInstance } from "fastify";
import { z } from "zod";
import { verifyAttestation } from "node-app-attest";
import { env } from "../config.js";
import { BadRequestError, ForbiddenError } from "../lib/errors.js";
import { AppAttestStore } from "../services/app-attest-store.js";

const VerifyAttestationBodySchema = z.object({
  keyId: z.string().min(1).max(128),
  challenge: z.string().uuid(),
  attestation: z.string().min(1)
});

export async function registerAppAttestRoutes(
  app: FastifyInstance,
  store: AppAttestStore
): Promise<void> {
  app.get("/v1/app-attest/challenge", async (_request, reply) => {
    if (!env.APP_ATTEST_REQUIRED) {
      throw new ForbiddenError("App Attest is not required for this environment.");
    }

    return reply.code(200).send({
      challenge: store.issueChallenge()
    });
  });

  app.post("/v1/app-attest/verify", async (request, reply) => {
    if (!env.APP_ATTEST_REQUIRED) {
      throw new ForbiddenError("App Attest is not required for this environment.");
    }

    const body = VerifyAttestationBodySchema.parse(request.body);
    if (!store.consumeChallenge(body.challenge)) {
      throw new ForbiddenError("Invalid or expired App Attest challenge.");
    }

    try {
      const result = verifyAttestation({
        attestation: Buffer.from(body.attestation, "base64"),
        challenge: body.challenge,
        keyId: body.keyId,
        bundleIdentifier: env.APP_BUNDLE_IDENTIFIER,
        teamIdentifier: env.APPLE_TEAM_IDENTIFIER,
        allowDevelopmentEnvironment: env.APP_ATTEST_ALLOW_DEVELOPMENT_ENVIRONMENT
      });

      store.storeAttestation({
        keyId: body.keyId,
        publicKey: String(result.publicKey),
        signCount: 0
      });

      return reply.code(204).send();
    } catch (error) {
      throw new BadRequestError(
        error instanceof Error ? error.message : "Invalid App Attest attestation."
      );
    }
  });
}
