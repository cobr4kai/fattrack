# Backend API Contract

## Endpoint

- `POST /v1/analyze`

## App request body

The app sends JSON with:

- `images.front|side|back.pose`
- `images.front|side|back.mimeType`
- `images.front|side|back.base64Data`
- `images.front|side|back.width`
- `images.front|side|back.height`
- `inputs.heightCm`
- `inputs.weightKg`
- `inputs.sex`
- `inputs.ageYears`
- `inputs.waistCm`
- `client.platform`
- `client.appVersion`
- `client.buildNumber`
- `client.locale`
- `client.timezone`

See [samples/analyze-request.sample.json](/Users/manee/OneDrive/Desktop/fattrack/samples/analyze-request.sample.json).

## Structured response schema

- `quality_pass: boolean`
- `quality_issues: string[]`
- `body_fat_range_low: number | null`
- `body_fat_range_high: number | null`
- `confidence: "low" | "medium" | "high"`
- `explanation_bullets: string[]`
  Four photo-led, measurement-informed bullets for the latest check-in only, with no exact input values or trend comparisons.
- `summary: string`
- `limitations: string`
- `recapture_guidance: string`

See [samples/analyze-response.sample.json](/Users/manee/OneDrive/Desktop/fattrack/samples/analyze-response.sample.json).

## OpenAI request shape

The backend sends:

- a wellness-only system instruction
- a user instruction with standardized inputs
- three `input_image` items
- a strict JSON schema via the Responses API `text.format`

See [samples/openai-responses-api-request.sample.json](/Users/manee/OneDrive/Desktop/fattrack/samples/openai-responses-api-request.sample.json).
