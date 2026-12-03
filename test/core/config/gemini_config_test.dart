import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:real_estate_app/core/config/gemini_config.dart';

void main() {
  group('GeminiConfig', () {
    test('defaults to gemini-flash-latest and hides apiKey in toString', () {
      const config = GeminiConfig(apiKey: 'secret-test-key-123');

      expect(config.isConfigured, isTrue);
      expect(config.model, 'gemini-flash-latest');
      expect(
        config.generateContentUri().toString(),
        'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent',
      );
      expect(config.toString(), isNot(contains('secret-test-key-123')));
    });

    test('fromEnv reads GEMINI_API_KEY and GEMINI_MODEL from dotenv', () {
      dotenv.loadFromString(
        envString: '''
GEMINI_API_KEY=local-dev-key
GEMINI_MODEL=gemini-flash-lite-latest
''',
      );

      final config = GeminiConfig.fromEnv();

      expect(config.isConfigured, isTrue);
      expect(config.apiKey, 'local-dev-key');
      expect(config.model, 'gemini-flash-lite-latest');
      expect(
        config.generateContentUri().toString(),
        contains('models/gemini-flash-lite-latest:generateContent'),
      );
    });

    test('isConfigured is false when apiKey is empty', () {
      dotenv.loadFromString(envString: 'GEMINI_API_KEY=');

      final config = GeminiConfig.fromEnv();

      expect(config.isConfigured, isFalse);
      expect(config.model, GeminiConfig.defaultModel);
    });
  });
}
