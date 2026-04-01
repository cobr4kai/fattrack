import { createHash, timingSafeEqual } from "node:crypto";
import type { AnalyzeRequest } from "@leancheck/shared";

export function verifyAnalyzeProofOfWork({
  payload,
  timestamp,
  nonce,
  proof,
  difficultyBits
}: {
  payload: AnalyzeRequest;
  timestamp: string;
  nonce: string;
  proof: string;
  difficultyBits: number;
}): boolean {
  const message = `${timestamp}.${nonce}.${canonicalizeAnalyzeRequest(payload)}`;
  const expectedProof = createHash("sha256").update(message).digest("hex");

  return safeEqualHex(expectedProof, proof) && hasLeadingZeroBits(expectedProof, difficultyBits);
}

type AnalyzeImage = AnalyzeRequest["images"][keyof AnalyzeRequest["images"]];

function canonicalizeAnalyzeRequest(payload: AnalyzeRequest): string {
  return JSON.stringify({
    images: {
      front: canonicalImage(payload.images.front),
      side: canonicalImage(payload.images.side),
      back: canonicalImage(payload.images.back)
    },
    inputs: canonicalInputs(payload),
    client: canonicalClient(payload)
  });
}

export function canonicalizeAnalyzeRequestData(payload: AnalyzeRequest): Buffer {
  return Buffer.from(canonicalizeAnalyzeRequest(payload), "utf8");
}

function canonicalImage(image: AnalyzeImage) {
  return {
    pose: image.pose,
    mimeType: image.mimeType,
    base64Data: image.base64Data,
    ...(image.width ? { width: image.width } : {}),
    ...(image.height ? { height: image.height } : {})
  };
}

function canonicalInputs(payload: AnalyzeRequest) {
  return {
    heightCm: payload.inputs.heightCm,
    weightKg: payload.inputs.weightKg,
    sex: payload.inputs.sex,
    ...(payload.inputs.ageYears ? { ageYears: payload.inputs.ageYears } : {}),
    ...(payload.inputs.waistCm ? { waistCm: payload.inputs.waistCm } : {})
  };
}

function canonicalClient(payload: AnalyzeRequest) {
  return {
    platform: payload.client.platform,
    appVersion: payload.client.appVersion,
    buildNumber: payload.client.buildNumber,
    locale: payload.client.locale,
    ...(payload.client.timezone ? { timezone: payload.client.timezone } : {})
  };
}

function safeEqualHex(left: string, right: string): boolean {
  const leftBuffer = Buffer.from(left, "hex");
  const rightBuffer = Buffer.from(right, "hex");

  if (leftBuffer.length !== rightBuffer.length) {
    return false;
  }

  return timingSafeEqual(leftBuffer, rightBuffer);
}

function hasLeadingZeroBits(hexDigest: string, difficultyBits: number): boolean {
  if (difficultyBits <= 0) {
    return true;
  }

  const fullBytes = Math.floor(difficultyBits / 8);
  const remainingBits = difficultyBits % 8;
  const digest = Buffer.from(hexDigest, "hex");

  for (let index = 0; index < fullBytes; index += 1) {
    if (digest[index] !== 0) {
      return false;
    }
  }

  if (remainingBits === 0) {
    return true;
  }

  const mask = 0xff << (8 - remainingBits);
  const nextByte = digest[fullBytes];
  if (nextByte === undefined) {
    return false;
  }

  return (nextByte & mask) === 0;
}
