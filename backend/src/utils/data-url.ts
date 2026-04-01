import type { AnalyzeRequest, PhotoPose } from "@leancheck/shared";
import { BadRequestError } from "../lib/errors.js";

export function imageByteLength(base64Data: string): number {
  return Buffer.byteLength(base64Data, "base64");
}

export function toDataUrl(
  image: AnalyzeRequest["images"][PhotoPose],
  maxImageBytes: number
): string {
  const size = imageByteLength(image.base64Data);

  if (size > maxImageBytes) {
    throw new BadRequestError(
      `${image.pose} image exceeds the ${Math.round(maxImageBytes / 1_000_000)} MB size limit.`
    );
  }

  return `data:${image.mimeType};base64,${image.base64Data}`;
}

