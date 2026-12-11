import 'package:flutter_test/flutter_test.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_dispatcher.dart';
import 'package:joycai_image_ai_toolkits/services/llm/llm_types.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/platforms.dart';
import 'package:joycai_image_ai_toolkits/services/llm/vendors/vendors.dart';

/// Routing facts for the Interactions wire: a manual chat route beside
/// generateContent, an image-protocol choice beside the native image surface,
/// never the auto route, and never offered by relays. The existing
/// (vendor, model) auto routes are pinned unchanged by
/// `wire_protocol_routing_test.dart` and `route_resolution_test.dart`.
void main() {
  group('chat route', () {
    test('Google vendors offer Interactions second, generateContent auto', () {
      for (final vendor in [
        Vendors.googleRest,
        Vendors.officialGoogle,
        Vendors.googleCloudVertex,
      ]) {
        final menu = LLMDispatcher.protocolMenu(vendor, 'gemini-4-neon');
        expect(menu.options, [
          WireProtocol.geminiChat,
          WireProtocol.geminiInteractions,
        ], reason: vendor);
        expect(menu.auto, WireProtocol.geminiChat, reason: vendor);
      }
    });

    test('a Gemini relay never offers Interactions', () {
      expect(LLMDispatcher.protocolMenu(Vendors.newApiGemini, 'gemini-4-neon').options, [
        WireProtocol.geminiChat,
      ]);
    });

    test('Interactions is a route of its own; the image face is not a route', () {
      expect(RouteKind.ofFace(WireProtocol.geminiInteractions), RouteKind.geminiInteractions);
      expect(RouteKind.geminiInteractions.id, 'gemini-interactions');
      expect(RouteKind.geminiInteractions.face, WireProtocol.geminiInteractions);
      // Media surfaces are not routes — the image face rides the primary route.
      expect(RouteKind.ofFace(WireProtocol.geminiInteractionsImage), isNull);
    });

    test('the Google platforms offer the Interactions route', () {
      expect(Platforms.byId(Platforms.google).offers(RouteKind.geminiInteractions), isTrue);
      expect(Platforms.byId(Platforms.googleCloud).offers(RouteKind.geminiInteractions), isTrue);
      // Relays and custom hosts do not.
      expect(Platforms.byId(Platforms.newapi).offers(RouteKind.geminiInteractions), isFalse);
      expect(Platforms.byId(Platforms.custom).offers(RouteKind.geminiInteractions), isFalse);
    });

    test('a pinned Interactions chat model resolves to that face', () {
      expect(
        LLMDispatcher.resolvedChatFace(
          channelType: Vendors.googleRest,
          modelId: 'gemini-4-neon',
          wireProtocol: 'gemini-interactions',
        ),
        WireProtocol.geminiInteractions,
      );
      // Unpinned stays generateContent.
      expect(
        LLMDispatcher.resolvedChatFace(channelType: Vendors.googleRest, modelId: 'gemini-4-neon'),
        WireProtocol.geminiChat,
      );
    });

    test('the request address is the interactions path on the route base', () {
      expect(
        LLMDispatcher.chatRequestUrl(
          WireProtocol.geminiInteractions,
          'https://generativelanguage.googleapis.com/v1beta',
        ),
        'https://generativelanguage.googleapis.com/v1beta/interactions',
      );
    });

    test('Interactions consumes reasoning effort and offers the Gemini 4 ladder', () {
      expect(LLMDispatcher.chatConsumesReasoningEffort(WireProtocol.geminiInteractions), isTrue);
      expect(
        LLMDispatcher.reasoningLadder(
          channelType: Vendors.googleRest,
          modelId: 'gemini-4-neon',
          wireProtocol: 'gemini-interactions',
        ),
        [
          null,
          ReasoningEffort.low,
          ReasoningEffort.medium,
          ReasoningEffort.high,
          ReasoningEffort.max,
        ],
      );
      // Carbon caps at high — no xhigh rung, no off.
      expect(
        LLMDispatcher.reasoningLadder(
          channelType: Vendors.googleRest,
          modelId: 'gemini-4-carbon',
          wireProtocol: 'gemini-interactions',
        ),
        [null, ReasoningEffort.low, ReasoningEffort.medium, ReasoningEffort.high],
      );
    });
  });

  group('image face', () {
    test('Google image models offer Interactions image, auto stays chatImage', () {
      for (final vendor in [Vendors.googleRest, Vendors.officialGoogle]) {
        final menu = LLMDispatcher.protocolMenu(vendor, 'gemini-3-pro-image', tag: 'image');
        expect(menu.options, contains(WireProtocol.geminiInteractionsImage), reason: vendor);
        expect(menu.auto, WireProtocol.chatImage, reason: vendor);
      }
    });

    test('a Gemini relay never offers Interactions image', () {
      final menu = LLMDispatcher.protocolMenu(
        Vendors.newApiGemini,
        'gemini-3-pro-image',
        tag: 'image',
      );
      expect(menu.options, isNot(contains(WireProtocol.geminiInteractionsImage)));
    });
  });

  group('Vertex base derivation', () {
    test('a project endpoint strips /publishers/google', () {
      expect(
        geminiInteractionsVertexBase(
          'https://aiplatform.googleapis.com/v1beta1/projects/p/locations/global/publishers/google',
        ),
        'https://aiplatform.googleapis.com/v1beta1/projects/p/locations/global',
      );
    });

    test('an Express endpoint is returned unchanged (refused at request time)', () {
      const express = 'https://aiplatform.googleapis.com/v1beta1/publishers/google';
      expect(geminiInteractionsVertexBase(express), express);
    });

    test('AI Studio derives the v1beta base', () {
      expect(
        geminiImageBase('https://generativelanguage.googleapis.com/v1'),
        'https://generativelanguage.googleapis.com/v1beta',
      );
      expect(
        geminiImageBase('https://generativelanguage.googleapis.com/v1beta'),
        'https://generativelanguage.googleapis.com/v1beta',
      );
    });
  });
}
