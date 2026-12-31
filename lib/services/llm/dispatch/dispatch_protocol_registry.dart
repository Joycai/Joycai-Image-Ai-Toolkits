import '../protocols/anthropic_chat_protocol.dart';
import '../protocols/ark_images_protocol.dart';
import '../protocols/dashscope_chat_protocol.dart';
import '../protocols/dashscope_images_async_protocol.dart';
import '../protocols/dashscope_images_protocol.dart';
import '../protocols/dashscope_video_protocol.dart';
import '../protocols/gemini_chat_protocol.dart';
import '../protocols/gemini_imagen_protocol.dart';
import '../protocols/gemini_interactions_protocol.dart';
import '../protocols/gemini_veo_protocol.dart';
import '../protocols/midjourney_protocol.dart';
import '../protocols/minimax_h3_base_video_protocol.dart';
import '../protocols/minimax_images_protocol.dart';
import '../protocols/minimax_video_protocol.dart';
import '../protocols/openai_chat_protocol.dart';
import '../protocols/openai_images_protocol.dart';
import '../protocols/openai_responses_protocol.dart';
import '../protocols/openai_videos_protocol.dart';
import '../protocols/xai_images_protocol.dart';
import '../protocols/xai_videos_protocol.dart';

// Lazily initialized, stateless layer-1 adapters. The dispatcher alone chooses
// which instance may serve a request.
final openaiChat = OpenAIChatProtocol();
final openaiResponses = OpenAIResponsesProtocol();
final openaiImages = OpenAIImagesProtocol();
final openaiVideos = OpenAIVideosProtocol();
final xaiImages = XaiImagesProtocol();
final dashscopeChat = DashScopeChatProtocol();
final dashscopeImages = DashScopeImagesProtocol();
final dashscopeImagesAsync = DashScopeImagesAsyncProtocol();
final dashscopeVideo = DashScopeVideoProtocol();
final minimaxImages = MiniMaxImagesProtocol();
final arkImages = ArkImagesProtocol();
final minimaxVideo = MiniMaxVideoProtocol();
final minimaxH3BaseVideo = MiniMaxH3BaseVideoProtocol();
final xaiVideos = XaiVideosProtocol();
final geminiChat = GeminiChatProtocol();
final geminiInteractions = GeminiInteractionsProtocol();
final imagen = GeminiImagenProtocol();
final veo = GeminiVeoProtocol();
final midjourney = MidjourneyProtocol();
final anthropicChat = AnthropicChatProtocol();

final openaiDiscovery = OpenAIDiscoveryProtocol();
final geminiDiscovery = GeminiDiscoveryProtocol();
final midjourneyDiscovery = MidjourneyDiscoveryProtocol();
final anthropicDiscovery = AnthropicDiscoveryProtocol();
