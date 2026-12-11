# Google Cloud Vertex AI / Gemini Enterprise Agent Platform

Protocol and deployment facts for accessing Gemini models through Google Cloud (`aiplatform.googleapis.com` and regional `<location>-aiplatform.googleapis.com`), as distinct from Google AI Studio (`generativelanguage.googleapis.com`).

## 1. Deployment Modes & Endpoints

All native Gemini calls append `/models/{MODEL_ID}:generateContent` or `/models/{MODEL_ID}:streamGenerateContent?alt=sse` to the base endpoint:

- **Express Mode (API Key, no Project ID / Region)**:
  - Base URL: `https://aiplatform.googleapis.com/v1beta1/publishers/google`
  - Uses a Google Cloud Express Mode API key (or standard GCP API key).
- **Project Endpoint (Global or Regional)**:
  - Global base URL: `https://aiplatform.googleapis.com/v1beta1/projects/{PROJECT_ID}/locations/global/publishers/google`
  - Regional base URL: `https://{LOCATION}-aiplatform.googleapis.com/v1beta1/projects/{PROJECT_ID}/locations/{LOCATION}/publishers/google`
- **OpenAI-Compatible Endpoint** (separate surface):
  - `https://{LOCATION}-aiplatform.googleapis.com/v1beta1/projects/{PROJECT_ID}/locations/{LOCATION}/endpoints/openapi/chat/completions`
  - Uses `Authorization: Bearer <OAuth2 token>` and `google/<model-id>` model IDs.

## 2. Authentication

- **API Key**: Sent in header `x-goog-api-key: <API_KEY>`. Do **not** send `Authorization: Bearer` with an API key, and avoid leaking keys in query strings (`?key=`).
- **OAuth 2.0 Access Token (ADC / IAM)**: Short-lived `ya29.*` tokens (for example from `gcloud auth print-access-token`) are sent in `Authorization: Bearer <ACCESS_TOKEN>` without `x-goog-api-key`. Supported on Project + Location endpoints (Express Mode uses API keys).
- **Service account JSON**: the channel's API key field may hold a complete service-account key document (the IAM-downloaded JSON, `type: "service_account"`, imported with the file button and stored compacted on one line in the existing `apiKey` column). Before each request the app signs a JWT with the private key and exchanges it at `oauth2.googleapis.com` (scope `https://www.googleapis.com/auth/cloud-platform`, through the channel's proxy), then sends the resulting `ya29.*` token as above. Tokens are cached in memory per `client_email|private_key_id` and renewed five minutes before expiry; they are never persisted. The first exchange also triggers the app's AI-consent prompt for `oauth2.googleapis.com`. A document is never sent as a credential header. Project endpoints only; Express Mode still needs an API key.

## 3. Schema Differences vs AI Studio (`generativelanguage.googleapis.com`)

- **Nano Banana 3 output MIME format (`imageOutputOptions` vs `responseFormat`)**:
  - AI Studio uses a single object: `generationConfig.responseFormat = {"image": {"mimeType": "IMAGE_PNG" | "IMAGE_JPEG"}}`.
  - On Google Cloud (`aiplatform.googleapis.com` `v1` / `v1beta1` REST schema), `generationConfig.responseFormat` is a repeated array (`ResponseFormat[]`) whose `ImageResponseFormat.MimeType` documents `IMAGE_JPEG`; sending a single object causes HTTP `400`. Instead, Google Cloud documents `generationConfig.imageConfig.imageOutputOptions = {"mimeType": "image/png" | "image/jpeg"}` alongside `imageConfig.background` (`AUTO`, `OPAQUE`, `TRANSPARENT`).
- **Safety settings & Thinking**:
  - `safetySettings` supports `BLOCK_LOW_AND_ABOVE`, `BLOCK_MEDIUM_AND_ABOVE`, `BLOCK_ONLY_HIGH`, `BLOCK_NONE`, and `OFF`.
  - `generationConfig.thinkingConfig` supports `includeThoughts`, `thinkingBudget`, and `thinkingLevel` (`MINIMAL`, `LOW`, `MEDIUM`, `HIGH`, `XHIGH`).
- **Model listing**:
  - `GET /v1/publishers/google/models` and project-scoped publisher paths (`GET .../projects/{PROJECT_ID}/locations/{LOCATION}/publishers/google/models`) return `404`.
  - Model Garden (`GET https://aiplatform.googleapis.com/v1beta1/publishers/google/models`) returns `{"publisherModels": [{"name": "publishers/google/models/..."}]}` rather than `{"models": [...]}`. Verified with a service-account token on 2026-12-11: `200`, 37 models, no `nextPageToken`. The app lists from this host path for every Vertex channel (generateContent and Interactions alike) and merges its built-in catalog behind the result.
  - The list is the platform catalog, not the project's entitlement: `gemini-2.5-flash` is listed but `generateContent` on that project returned `404`.
- **Interactions API**: `POST .../{v1,v1beta1}/projects/{P}/locations/global/interactions` accepts `gemini-4-hydrogen` (`200`, `completed`); `gemini-2.5-flash` and `gemini-3-flash-preview` return `400 not supported by the Interactions API`.
- **Veo LRO polling**:
  - Submitting uses `POST .../models/{MODEL_ID}:predictLongRunning`.
  - Polling on Google Cloud uses `POST .../models/{MODEL_ID}:fetchPredictOperation` with JSON body `{"operationName": "<operation_name>"}` (unlike AI Studio's `GET /{operationName}`). Inline base64 videos (`response.videos[].bytesBase64Encoded`) are decoded and saved automatically; Cloud Storage outputs (`gcsUri`, returned when a request sets `storageUri`) are not downloadable, so submit without `storageUri`.

## 4. Region Routing & Model Availability

- Express Mode (`/v1beta1/publishers/google`) routes the API key to the project's default region (observed as `asia-southeast1`).
- Models served only on the `global` location (such as `gemini-nano-banana-3`) return `404 NOT_FOUND` on Express Mode when the key resolves to a regional location. Use the **Project Endpoint** preset (`https://aiplatform.googleapis.com/v1beta1/projects/{PROJECT_ID}/locations/global/publishers/google`) with your numeric or string `PROJECT_ID` and `locations/global`.

## 5. Live Verification (2026-12-09)

- **Express Mode** (`/v1beta1/publishers/google`, `gemini-nano-banana-3`): returned `404 NOT_FOUND` (routed to `locations/asia-southeast1`), confirming auth passed and regional routing excluded `gemini-nano-banana-3`.
- **Project Endpoint (`locations/global`)**, `gemini-nano-banana-3`: returned `200 OK` (~7.8 s) for `1K` generation (`1,120` image output tokens).
- **Native alpha & format on `v1`**: `generationConfig.imageConfig.background: "TRANSPARENT"` combined with `imageConfig.imageOutputOptions.mimeType: "image/png"` returned `200 OK` (~10.2 s) with a `1024×1024` 8-bit RGBA PNG (`1,120` image output tokens).

## Sources

- [GenerateContent REST reference (`v1`)](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/rest/v1/projects.locations.endpoints/generateContent)
- [Function calling & REST examples](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/models/function-calling)
- [Express Mode overview & REST reference](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/start/express-mode/overview)
- [Google Cloud API keys & ADC auth](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/start/api-keys)
- [Publisher models `list` reference (`v1beta1`)](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/rest/v1beta1/publishers.models/list)
- [`ImageConfig` & `ImageOutputOptions` schema (`v1`)](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/rest/v1/projects.locations.tuningJobs)

## gemini-nano-banana-3 live re-test (2026-12-11, service account, project endpoint, v1beta1, global)

| API | Request | Result |
|---|---|---|
| generateContent | text → image, `responseModalities [TEXT, IMAGE]` | 200, ~12 s, JPEG |
| generateContent | `imageConfig.imageOutputOptions.mimeType=image/png` + `background=TRANSPARENT` | 200, ~15 s, PNG |
| generateContent | `imageSize=4K` | 200, ~23 s |
| generateContent | `us-central1` | 404 (global only) |
| Interactions | `response_format {type: image}` | 200, ~10 s, 1,120 image tokens |
| Interactions | `response_format` + `aspect_ratio 16:9`, `image_size 2K`, `background transparent`, `mime_type image/png` | 200, ~21 s, 1,680 image tokens |
| Interactions | `generation_config.thinking_level=high` | 200, ~12 s, 1,323 thought tokens |
| Interactions | top-level `response_modalities` | 400 `Unknown parameter` (the app does not send it) |

Not verified (HTTP 429 RESOURCE_EXHAUSTED, project quota, not a capability answer): generateContent 2K + 16:9, `512` / `1:8`, googleSearch grounding, `thinkingConfig`, JPEG `compressionQuality`, and 8K on either API.
