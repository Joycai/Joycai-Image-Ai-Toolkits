import '../llm_types.dart';

/// Surface a single-shot [response] through the chunk protocol.
Stream<LLMResponseChunk> singleShotChunks(LLMResponse response) async* {
  if (response.text.isNotEmpty) {
    yield LLMResponseChunk(textPart: response.text);
  }
  // Each picture says how many references it was made from — and what the
  // provider charged, where it said — so a consumer that stops before the
  // closing chunk still bills them, and by the provider's figure rather
  // than the table's.
  final perImage = response.metadata;
  for (final (i, img) in response.generatedImages.indexed) {
    yield LLMResponseChunk(
      imagePart: img,
      metadata: perImage,
      imageLayer: i < response.imageLayers.length ? response.imageLayers[i] : null,
    );
  }
  yield LLMResponseChunk(metadata: response.metadata, isDone: true);
}
