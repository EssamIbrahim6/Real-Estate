import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

/// Configuration layer for Gemini AI Smart Search.
///
/// SECURITY NOTE: Loading `GEMINI_API_KEY` from `.env` via `flutter_dotenv`
/// is intended for local development only. Bundling `.env` as a Flutter asset
/// embeds the key inside the compiled application package, so a distributed
/// mobile binary cannot protect a client-side API key from extraction.
/// For production, route Gemini requests through a secure backend proxy.
class GeminiConfig {
  static const String defaultModel = 'gemini-flash-latest';
  static const String defaultFallbackModel = 'gemini-flash-lite-latest';
  static const String defaultBaseUrl =
      'https://generativelanguage.googleapis.com/v1beta';

  final String apiKey;
  final String model;
  final String? fallbackModel;
  final String baseUrl;
  final Duration timeout;

  const GeminiConfig({
    required this.apiKey,
    this.model = defaultModel,
    this.fallbackModel,
    this.baseUrl = defaultBaseUrl,
    this.timeout = const Duration(seconds: 15),
  });

  bool get isConfigured => apiKey.trim().isNotEmpty;

  Uri generateContentUri([String? modelOverride]) {
    final targetModel = (modelOverride ?? model).trim();
    return Uri.parse('$baseUrl/models/$targetModel:generateContent');
  }

  /// Loads `.env` into `flutter_dotenv` during app startup without throwing
  /// if the file is absent in test or CI environments.
  static Future<void> loadEnv({String fileName = '.env'}) async {
    try {
      await dotenv.load(fileName: fileName);
    } catch (e) {
      debugPrint('Environment file "$fileName" not loaded: $e');
    }
  }

  /// Reads configuration from loaded `.env` variables, falling back to
  /// `--dart-define` values when `.env` is unavailable.
  factory GeminiConfig.fromEnv({
    Duration timeout = const Duration(seconds: 15),
  }) {
    const defineKey = String.fromEnvironment('GEMINI_API_KEY');
    const defineModel = String.fromEnvironment('GEMINI_MODEL');
    const defineFallbackModel = String.fromEnvironment('GEMINI_FALLBACK_MODEL');

    final envKey = dotenv.isInitialized
        ? dotenv.maybeGet('GEMINI_API_KEY')
        : null;
    final envModel = dotenv.isInitialized
        ? dotenv.maybeGet('GEMINI_MODEL')
        : null;
    final envFallbackModel = dotenv.isInitialized
        ? dotenv.maybeGet('GEMINI_FALLBACK_MODEL')
        : null;

    final resolvedKey = (envKey ?? '').trim().isNotEmpty
        ? envKey!.trim()
        : defineKey.trim();
    final resolvedModel = (envModel ?? '').trim().isNotEmpty
        ? envModel!.trim()
        : (defineModel.trim().isNotEmpty ? defineModel.trim() : defaultModel);
    final rawFallback = (envFallbackModel ?? '').trim().isNotEmpty
        ? envFallbackModel!.trim()
        : defineFallbackModel.trim();
    final resolvedFallback = rawFallback.isNotEmpty
        ? rawFallback
        : (resolvedModel == defaultModel ? defaultFallbackModel : null);

    return GeminiConfig(
      apiKey: resolvedKey,
      model: resolvedModel,
      fallbackModel: resolvedFallback,
      timeout: timeout,
    );
  }

  @override
  String toString() =>
      'GeminiConfig(model: $model, isConfigured: $isConfigured)';
}
