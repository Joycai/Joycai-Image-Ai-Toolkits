import 'dart:async';
import 'dart:io';
import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/widgets.dart' show basicLocaleListResolution;

import '../../l10n/app_localizations.dart';
import '../llm/llm_config_resolver.dart';
import '../llm/llm_errors.dart';
import '../privacy/ai_consent_service.dart';

class ImageGenerationFailure implements Exception {
  const ImageGenerationFailure(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Small, persisted public error contract. Unknown failures never expose a stack,
/// credential, signed URL or filesystem exception to an external client.
Map<String, dynamic> taskFailure(Object error, {Locale? locale}) {
  final code = switch (error) {
    AiConsentRequired() => 'consentRequired',
    TimeoutException() => 'timeout',
    SocketException() => 'connectionFailed',
    ImageGenerationFailure() => 'noUsableImage',
    LLMApiException(isContentBlocked: true) => 'contentBlocked',
    LLMApiException(statusCode: 401 || 403) => 'providerAuthentication',
    LLMApiException(statusCode: 429) => 'rateLimited',
    LLMApiException() => 'providerError',
    LLMConfigException() => 'configurationChanged',
    VideoJobOriginFailure.missing => 'videoJobOriginMissing',
    VideoJobOriginFailure.invalid => 'videoJobOriginInvalid',
    VideoJobOriginFailure.changed => 'videoJobOriginChanged',
    FileSystemException() => 'fileError',
    _ => 'generationFailed',
  };
  return {
    'code': code,
    'message': error is VideoJobOriginFailure
        ? videoJobOriginMessage(error, locale)
        : switch (code) {
            'consentRequired' => 'AI data sharing permission is required in the application. Review Settings > About before retrying.',
            'timeout' =>
              'The provider request timed out. It may still have been processed upstream.',
            'connectionFailed' => 'Could not connect to the configured provider.',
            'noUsableImage' => 'The provider returned no usable image. It may have replied with text or refused the request.',
            'contentBlocked' => 'The provider blocked this request.',
            'providerAuthentication' => 'The provider rejected the configured credentials.',
            'rateLimited' => 'The provider rate limit was reached.',
            'configurationChanged' =>
              'The configured model or generation route is unavailable or changed.',
            'fileError' => 'An input or output file could not be read or written.',
            _ => 'Generation failed. Check the task log in the application for provider details.',
          },
    if (error case LLMApiException(:final statusCode?)) 'upstreamStatus': statusCode,
    'retrySafe': false,
  };
}

String videoJobOriginMessage(VideoJobOriginFailure error, Locale? locale) {
  final supported = basicLocaleListResolution(
    locale == null ? PlatformDispatcher.instance.locales : [locale],
    AppLocalizations.supportedLocales,
  );
  final l10n = lookupAppLocalizations(supported);
  return switch (error) {
    VideoJobOriginFailure.missing => l10n.videoJobOriginMissing,
    VideoJobOriginFailure.invalid => l10n.videoJobOriginInvalid,
    VideoJobOriginFailure.changed => l10n.videoJobOriginChanged,
  };
}
