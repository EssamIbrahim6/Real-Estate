import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:real_estate_app/core/config/gemini_config.dart';
import 'package:real_estate_app/core/errors/exceptions.dart';
import 'package:real_estate_app/features/search/data/datasources/smart_search_ai_remote_data_source.dart';

http.Response _validResponse() => http.Response(
  jsonEncode({
    'candidates': [
      {
        'finishReason': 'STOP',
        'content': {
          'parts': [
            {
              'text': jsonEncode({
                'intent': 'property_search',
                'location_terms': [],
                'amenities': [],
                'keywords': [],
                'unsupported_filters': [],
              }),
            },
          ],
        },
      },
    ],
  }),
  200,
);

void main() {
  const config = GeminiConfig(
    apiKey: 'test-key-value',
    model: 'gemini-flash-latest',
    fallbackModel: 'gemini-flash-lite-latest',
  );

  test('sends X-goog-api-key and parses valid Gemini JSON response', () async {
    late http.Request capturedRequest;
    final client = MockClient((request) async {
      capturedRequest = request;
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'candidates': [
              {
                'finishReason': 'STOP',
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
                        'intent': 'property_search',
                        'city': 'Cairo',
                        'district': 'New Cairo',
                        'location_terms': ['New Cairo', 'القاهرة الجديدة'],
                        'property_type': 'apartment',
                        'listing_type': null,
                        'max_price': 3000000,
                        'bedrooms': 3,
                        'amenities': [],
                        'keywords': [],
                        'unsupported_filters': [],
                      }),
                    },
                  ],
                },
              },
            ],
          }),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final dataSource = SmartSearchAiRemoteDataSourceImpl(
      config: config,
      client: client,
    );

    final result = await dataSource.parseNaturalLanguageQuery(
      'عايز شقة في القاهرة الجديدة أقل من 3 مليون فيها 3 غرف',
    );

    expect(
      capturedRequest.url.toString(),
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent',
    );
    expect(capturedRequest.headers['X-goog-api-key'], 'test-key-value');
    expect(result.city, 'Cairo');
    expect(result.district, 'New Cairo');
    expect(result.propertyType, 'apartment');
    expect(result.maxPrice, 3000000);
    expect(result.bedrooms, 3);
  });

  test('falls back to fallbackModel when primary returns HTTP 503', () async {
    final requestedUrls = <String>[];
    final client = MockClient((request) async {
      requestedUrls.add(request.url.toString());
      if (requestedUrls.length == 1) {
        return http.Response('Service Unavailable', 503);
      }
      return http.Response.bytes(
        utf8.encode(
          jsonEncode({
            'candidates': [
              {
                'finishReason': 'STOP',
                'content': {
                  'parts': [
                    {
                      'text': jsonEncode({
                        'intent': 'property_search',
                        'city': 'Giza',
                        'district': 'Sheikh Zayed',
                        'location_terms': ['Sheikh Zayed', 'الشيخ زايد'],
                        'property_type': 'villa',
                        'listing_type': 'sale',
                        'amenities': ['Swimming Pool'],
                        'keywords': [],
                        'unsupported_filters': [],
                      }),
                    },
                  ],
                },
              },
            ],
          }),
        ),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });

    final dataSource = SmartSearchAiRemoteDataSourceImpl(
      config: config,
      client: client,
    );

    final result = await dataSource.parseNaturalLanguageQuery(
      'فيلا للبيع في الشيخ زايد فيها حمام سباحة',
    );

    expect(requestedUrls, [
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-latest:generateContent',
      'https://generativelanguage.googleapis.com/v1beta/models/gemini-flash-lite-latest:generateContent',
    ]);
    expect(result.propertyType, 'villa');
    expect(result.amenities, ['Swimming Pool']);
  });

  test('retries temporary 429 responses and respects Retry-After', () async {
    var requests = 0;
    final delays = <Duration>[];
    final dataSource = SmartSearchAiRemoteDataSourceImpl(
      config: config,
      client: MockClient((_) async {
        requests++;
        if (requests == 1) {
          return http.Response(
            '{"error":{"message":"Rate limit reached"}}',
            429,
            headers: {'retry-after': '2'},
          );
        }
        return _validResponse();
      }),
      wait: (duration) async => delays.add(duration),
      random: () => 0,
    );

    await dataSource.parseNaturalLanguageQuery('apartment in cairo');

    expect(requests, 2);
    expect(delays, [const Duration(seconds: 2)]);
  });

  test('does not retry quota exhaustion', () async {
    var requests = 0;
    final dataSource = SmartSearchAiRemoteDataSourceImpl(
      config: config,
      client: MockClient((_) async {
        requests++;
        return http.Response(
          '{"error":{"message":"Quota exceeded for this project"}}',
          429,
        );
      }),
      wait: (_) async {},
    );

    await expectLater(
      dataSource.parseNaturalLanguageQuery('apartment in cairo'),
      throwsA(
        predicate<ServerException>(
          (error) => error.statusCode == 429 && error.message.contains('quota'),
        ),
      ),
    );
    expect(requests, 1);
  });

  test('coalesces concurrent requests for the same query', () async {
    final responseCompleter = Completer<http.Response>();
    var requests = 0;
    final dataSource = SmartSearchAiRemoteDataSourceImpl(
      config: config,
      client: MockClient((_) {
        requests++;
        return responseCompleter.future;
      }),
    );

    final first = dataSource.parseNaturalLanguageQuery('Apartment in Cairo');
    final second = dataSource.parseNaturalLanguageQuery('Apartment in Cairo');
    responseCompleter.complete(_validResponse());

    final results = await Future.wait([first, second]);
    expect(requests, 1);
    expect(results.first.intent, 'property_search');
  });

  test(
    'handles unconfigured API key, rate limit 429, timeout, and network errors',
    () async {
      final unconfigured = SmartSearchAiRemoteDataSourceImpl(
        config: const GeminiConfig(apiKey: ''),
        client: MockClient((_) async => http.Response('{}', 200)),
      );
      expect(
        () => unconfigured.parseNaturalLanguageQuery('apartment in cairo'),
        throwsA(isA<ValidationException>()),
      );

      final rateLimited = SmartSearchAiRemoteDataSourceImpl(
        config: config,
        client: MockClient((_) async => http.Response('Quota exceeded', 429)),
      );
      expect(
        () => rateLimited.parseNaturalLanguageQuery('apartment in cairo'),
        throwsA(
          predicate<ServerException>(
            (e) => e.statusCode == 429 && !e.message.contains('test-key-value'),
          ),
        ),
      );

      final timedOut = SmartSearchAiRemoteDataSourceImpl(
        config: config,
        client: MockClient((_) => throw TimeoutException('timeout')),
      );
      expect(
        () => timedOut.parseNaturalLanguageQuery('apartment in cairo'),
        throwsA(isA<NetworkException>()),
      );

      final offline = SmartSearchAiRemoteDataSourceImpl(
        config: config,
        client: MockClient((_) => throw const SocketException('offline')),
      );
      expect(
        () => offline.parseNaturalLanguageQuery('apartment in cairo'),
        throwsA(isA<NetworkException>()),
      );
    },
  );

  test('handles safety block and empty candidates', () async {
    final blocked = SmartSearchAiRemoteDataSourceImpl(
      config: config,
      client: MockClient(
        (_) async => http.Response(
          jsonEncode({
            'candidates': [
              {'finishReason': 'SAFETY'},
            ],
          }),
          200,
        ),
      ),
    );
    expect(
      () => blocked.parseNaturalLanguageQuery('apartment in cairo'),
      throwsA(isA<ServerException>()),
    );

    final empty = SmartSearchAiRemoteDataSourceImpl(
      config: config,
      client: MockClient(
        (_) async => http.Response(jsonEncode({'candidates': []}), 200),
      ),
    );
    expect(
      () => empty.parseNaturalLanguageQuery('apartment in cairo'),
      throwsA(isA<ServerException>()),
    );
  });
}
