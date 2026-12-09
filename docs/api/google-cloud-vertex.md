# Google Cloud Vertex AI / Gemini Enterprise Agent Platform

Protocol and deployment facts for accessing Gemini models through Google Cloud (`aiplatform.googleapis.com` and regional `<location>-aiplatform.googleapis.com`), as distinct from Google AI Studio (`generativelanguage.googleapis.com`).

## 1. Deployment Modes & Endpoints

All native Gemini calls append `/models/{MODEL_ID}:generateContent` or `/models/{MODEL_ID}:streamGenerateContent?alt=sse` to the base endpoint:

- **Express Mode (API Key, no Project ID / Region)**:
  - Base URL: `https://aiplatform.googleapis.com/v1/publishers/google`
  - Uses a Google Cloud Express Mode API key (or standard GCP API key).
- **Project Endpoint (Global or Regional)**:
  - Global base URL: `https://aiplatform.googleapis.com/v1/projects/{PROJECT_ID}/locations/global/publishers/google`
  - Regional base URL: `https://{LOCATION}-aiplatform.googleapis.com/v1/projects/{PROJECT_ID}/locations/{LOCATION}/publishers/google`
- **OpenAI-Compatible Endpoint** (separate surface):
  - `https://{LOCATION}-aiplatform.googleapis.com/v1beta1/projects/{PROJECT_ID}/locations/{LOCATION}/endpoints/openapi/chat/completions`
  - Uses `Authorization: Bearer <OAuth2 token>` and `google/<model-id>` model IDs.

## 2. Authentication

- **API Key**: Sent in header `x-goog-api-key: <API_KEY>`. Do **not** send `Authorization: Bearer` with an API key, and avoid leaking keys in query strings (`?key=`).
- **OAuth 2.0 Access Token (ADC / IAM)**: Short-lived `ya29.*` tokens (for example from `gcloud auth print-access-token`) are sent in `Authorization: Bearer <ACCESS_TOKEN>` without `x-goog-api-key`. Supported on Project + Location endpoints (Express Mode uses API keys).

## 3. Schema Differences vs AI Studio (`generativelanguage.googleapis.com`)

- **Nano Banana 3 output MIME format (`imageOutputOptions` vs `responseFormat`)**:
  - AI Studio uses a single object: `generationConfig.responseFormat = {"image": {"mimeType": "IMAGE_PNG" | "IMAGE_JPEG"}}`.
  - On Google Cloud (`aiplatform.googleapis.com` `v1` / `v1beta1` REST schema), `generationConfig.responseFormat` is a repeated array (`ResponseFormat[]`) whose `ImageResponseFormat.MimeType` documents `IMAGE_JPEG`; sending a single object causes HTTP `400`. Instead, Google Cloud documents `generationConfig.imageConfig.imageOutputOptions = {"mimeType": "image/png" | "image/jpeg"}` alongside `imageConfig.background` (`AUTO`, `OPAQUE`, `TRANSPARENT`).
- **Safety settings & Thinking**:
  - `safetySettings` supports `BLOCK_LOW_AND_ABOVE`, `BLOCK_MEDIUM_AND_ABOVE`, `BLOCK_ONLY_HIGH`, `BLOCK_NONE`, and `OFF`.
  - `generationConfig.thinkingConfig` supports `includeThoughts`, `thinkingBudget`, and `thinkingLevel` (`MINIMAL`, `LOW`, `MEDIUM`, `HIGH`, `XHIGH`).
- **Model listing**:
  - Express Mode (`GET /v1/publishers/google/models`) and project-scoped publisher paths (`GET .../projects/{PROJECT_ID}/locations/{LOCATION}/publishers/google/models`) return `404`.
  - Model Garden (`GET .../v1beta1/publishers/google/models`) returns `{"publisherModels": [{"name": "publishers/google/models/..."}]}` rather than `{"models": [...]}`.
- **Veo LRO polling**:
  - Submitting uses `POST .../models/{MODEL_ID}:predictLongRunning`.
  - Polling on Google Cloud uses `POST .../models/{MODEL_ID}:fetchPredictOperation` with JSON body `{"operationName": "<operation_name>"}` (unlike AI Studio's `GET /{operationName}`). Outputs are returned as Cloud Storage URIs (`gs://...`) or base64 video payloads (`response.videos`).

## Sources

- [GenerateContent REST reference (`v1`)](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/rest/v1/projects.locations.endpoints/generateContent)
- [Function calling & REST examples](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/models/function-calling)
- [Express Mode overview & REST reference](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/start/express-mode/overview)
- [Google Cloud API keys & ADC auth](https://docs.cloud.google.com/vertex-ai/generative-ai/docs/start/api-keys)
- [Publisher models `list` reference (`v1beta1`)](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/rest/v1beta1/publishers.models/list)
- [`ImageConfig` & `ImageOutputOptions` schema (`v1`)](https://docs.cloud.google.com/gemini-enterprise-agent-platform/reference/rest/v1/projects.locations.tuningJobs)
