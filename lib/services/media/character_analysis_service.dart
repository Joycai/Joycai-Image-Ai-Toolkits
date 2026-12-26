import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show compute, debugPrint;
import 'package:image/image.dart' as img;

import '../../models/image_processing.dart';
import '../db/database_service.dart';
import '../llm/llm_service.dart';
import '../llm/llm_types.dart';

typedef CharacterVisionRequest = Future<String> Function(int modelId, LLMMessage message);

const String kCharacterLandmarkPrompt =
    'Analyze this anime/VTuber character illustration (which may be bust-up, half-body, or '
    'full-body) and locate exact normalized coordinates (0.0 to 1.0, where x=0 is left edge, '
    'x=1 is right edge, y=0 is top edge, y=1 is bottom edge).\n'
    'Return ONLY valid JSON with this exact schema:\n'
    '{\n'
    '  "hasTwinTails": boolean,\n'
    '  "hasLongBackHair": boolean,\n'
    '  "landmarks": {\n'
    '    "headPivot": { "x": number, "y": number },\n'
    '    "headCenter": { "x": number, "y": number },\n'
    '    "faceRadius": { "rx": number, "ry": number },\n'
    '    "leftEye": { "x": number, "y": number, "w": number, "h": number },\n'
    '    "rightEye": { "x": number, "y": number, "w": number, "h": number },\n'
    '    "mouth": { "x": number, "y": number, "w": number, "h": number },\n'
    '    "leftBrow": { "x": number, "y": number, "w": number },\n'
    '    "rightBrow": { "x": number, "y": number, "w": number },\n'
    '    "leftCheek": { "x": number, "y": number },\n'
    '    "rightCheek": { "x": number, "y": number },\n'
    '    "bustCenter": { "x": number, "y": number, "w": number, "h": number },\n'
    '    "hairRootL": { "x": number, "y": number },\n'
    '    "hairRootR": { "x": number, "y": number },\n'
    '    "bangsRoot": { "x": number, "y": number }\n'
    '  }\n'
    '}';

/// Optional Stage 1 multimodal analysis predicting character hair features and
/// clamped normalized facial/rigging landmarks (`komarig/v1` schema).
class CharacterAnalysisService {
  CharacterAnalysisService({DatabaseService? database, this.request})
    : _llm = LLMService(database: database);

  final LLMService _llm;
  final CharacterVisionRequest? request;

  Future<CharacterAnalysisResult> analyze({
    required ImageProcessingSource source,
    required int modelId,
  }) async {
    try {
      final png = await compute(_prepareVisionPng, source.png);
      final message = LLMMessage(
        role: LLMRole.user,
        content: kCharacterLandmarkPrompt,
        attachments: [LLMAttachment.fromBytes(png, 'image/png')],
      );
      final rawText = request != null
          ? await request!(modelId, message)
          : (await _llm.request(
              modelIdentifier: modelId,
              messages: [message],
              useStream: false,
            )).text;
      return parseResponse(rawText);
    } on Object catch (error) {
      debugPrint('CharacterAnalysisService fallback to defaults: $error');
      return CharacterAnalysisResult.fallback();
    }
  }

  static List<String> _extractJsonObjects(String text) {
    final objects = <String>[];
    var depth = 0;
    var start = -1;
    var inString = false;
    var escaped = false;
    for (var i = 0; i < text.length; i++) {
      final code = text.codeUnitAt(i);
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (code == 0x5C /* \ */ ) {
          escaped = true;
        } else if (code == 0x22 /* " */ ) {
          inString = false;
        }
        continue;
      }
      if (code == 0x22 /* " */ ) {
        if (depth > 0) inString = true;
        continue;
      }
      if (code == 0x7B /* { */ ) {
        if (depth == 0) start = i;
        depth++;
      } else if (code == 0x7D /* } */ && depth > 0) {
        depth--;
        if (depth == 0 && start >= 0) {
          objects.add(text.substring(start, i + 1));
          start = -1;
        }
      }
    }
    return objects;
  }

  static CharacterAnalysisResult parseResponse(String rawText) {
    final candidates = _extractJsonObjects(rawText);
    if (candidates.isEmpty) {
      final trimmed = rawText.trim();
      if (trimmed.isNotEmpty) candidates.add(trimmed);
    }
    for (final jsonText in candidates) {
      try {
        final decoded = jsonDecode(jsonText);
        if (decoded is! Map<String, dynamic>) continue;
        final landmarks = decoded['landmarks'];
        if (landmarks is! Map<String, dynamic> ||
            landmarks['leftEye'] is! Map ||
            landmarks['rightEye'] is! Map) {
          continue;
        }
        return CharacterAnalysisResult(
          landmarks: CharacterLandmarks.fromJson(landmarks),
          hasTwinTails: decoded['hasTwinTails'] == true,
          hasLongBackHair: decoded['hasLongBackHair'] != false,
          detected: true,
        );
      } on Object {
        continue;
      }
    }
    return CharacterAnalysisResult.fallback();
  }
}

Uint8List _prepareVisionPng(Uint8List pngBytes) {
  final decoded = img.decodePng(pngBytes);
  if (decoded == null) return pngBytes;
  const maxEdge = 1024;
  if (math.max(decoded.width, decoded.height) <= maxEdge) return pngBytes;
  final resized = img.copyResize(
    decoded,
    width: decoded.width >= decoded.height ? maxEdge : null,
    height: decoded.height > decoded.width ? maxEdge : null,
    interpolation: img.Interpolation.average,
  );
  return img.encodePng(resized);
}
