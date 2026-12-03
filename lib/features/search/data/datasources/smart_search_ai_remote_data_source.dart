import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:http/http.dart' as http;

import '../../../../core/config/gemini_config.dart';
import '../../../../core/errors/exceptions.dart';
import '../models/smart_search_criteria_model.dart';

abstract class SmartSearchAiRemoteDataSource {
  Future<SmartSearchCriteriaModel> parseNaturalLanguageQuery(String query);
}

class SmartSearchAiRemoteDataSourceImpl
    implements SmartSearchAiRemoteDataSource {
  final GeminiConfig _config;
  final http.Client _client;
  final Future<void> Function(Duration) _wait;
  final double Function() _random;
  final Map<String, Future<SmartSearchCriteriaModel>> _pendingRequests = {};

  SmartSearchAiRemoteDataSourceImpl({
    required this._config,
    required this._client,
    Future<void> Function(Duration)? wait,
    double Function()? random,
  }) : _wait = wait ?? _defaultWait,
       _random = random ?? _randomUnit;

  static Future<void> _defaultWait(Duration duration) =>
      Future<void>.delayed(duration);

  static double _randomUnit() => Random().nextDouble();

  static const int _maxRateLimitRetries = 2;
  static const Duration _maxRetryWait = Duration(seconds: 30);

  static const String _systemPrompt = '''
You are a real estate search query parser for an Egyptian real estate mobile app.
Users write queries in Egyptian Arabic, Modern Standard Arabic, or English.
Your ONLY job is to extract structured search filters as strict JSON. NEVER invent, fabricate, or return property listings.

Rules:
1. Parse Egyptian Arabic numbers and colloquialisms accurately:
   - "3 مليون" / "٣ مليون" / "3M" -> 3000000
   - "مليون ونص" / "1.5 مليون" -> 1500000
   - "نص مليون" -> 500000
   - "15 ألف" / "١٥ الف" / "15k" -> 15000
   - Arabic-Indic digits (٠١٢٣٤٥٦٧٨٩) -> standard numbers
2. Supported property_type values ONLY:
   apartment, villa, house, office, studio, commercial, townhouse, penthouse, land, chalet.
   Map Arabic terms: شقة -> apartment, فيلا -> villa, منزل/بيت -> house, مكتب -> office, استوديو -> studio, تجاري/محل -> commercial, تاون هاوس -> townhouse, بنتهاوس -> penthouse, أرض -> land, شاليه -> chalet.
3. Supported listing_type values ONLY:
   sale (للبيع / شراء), rent (للإيجار / إيجار), or null if NOT clearly stated by the user. Do NOT guess listing_type if ambiguous.
4. Locations (city, district, location_terms):
   - Set city to canonical English city name when identifiable (e.g., "Cairo", "Giza", "Alexandria", "Hurghada", "Sharm El Sheikh", "New Alamein", "North Coast", "Ain Sokhna").
   - For districts inside Greater Cairo/Giza (e.g., New Cairo / القاهرة الجديدة, Fifth Settlement / التجمع الخامس, Nasr City / مدينة نصر, Maadi / المعادي, Zamalek / الزمالك, Heliopolis / مصر الجديدة, Madinaty / مدينتي, Rehab / الرحاب -> city: "Cairo"; Sheikh Zayed / الشيخ زايد, 6th of October / 6 أكتوبر, Haram / الهرم, Dokki / الدقي, Mohandessin / المهندسين -> city: "Giza"), set BOTH city and district (canonical English).
   - Populate location_terms with BOTH English and Arabic forms of the requested district/city so database text matching works regardless of listing language.
5. Supported amenities (normalize to these exact English labels when matched):
   WiFi, Parking, Air Conditioning, Elevator, Swimming Pool, Garden, Gym, Security, Balcony.
   Map Arabic amenities: حمام سباحة/مسبح -> Swimming Pool, جراج/موقف -> Parking, تكييف -> Air Conditioning, أسانسير/مصعد -> Elevator, واي فاي/انترنت -> WiFi, حديقة -> Garden, جيم -> Gym, أمن/حراسة -> Security, بلكونة/تراس -> Balcony.
6. keywords:
   - Include ONLY specific extra searchable property attributes NOT already captured by structured fields (e.g., "duplex", "sea view", "corner").
   - NEVER include conversational filler words (like عايز, محتاج, في, أقل من, فيها, find, looking for, under) or words already mapped to city, district, property_type, listing_type, or amenities.
7. unsupported_filters:
   - If the user requests constraints that cannot be accurately filtered by the schema (e.g. installment/payment plans like بالتقسيط, specific floor number like الدور الثالث, pet policy, view requirements not guaranteed as fields, non-EGP currency conversion like USD/SAR), list short clear descriptions in unsupported_filters instead of silently ignoring them.
8. intent:
   - "property_search": query expresses property search criteria.
   - "clarify": query is too vague to search (set a short clarification_question in the user's language).
   - "out_of_scope": query is unrelated to real estate search (set a short polite clarification_question in the user's language).
''';

  static const Map<String, dynamic> _responseSchema = {
    'type': 'OBJECT',
    'properties': {
      'intent': {
        'type': 'STRING',
        'enum': ['property_search', 'clarify', 'out_of_scope'],
      },
      'city': {'type': 'STRING', 'nullable': true},
      'district': {'type': 'STRING', 'nullable': true},
      'location_terms': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'property_type': {'type': 'STRING', 'nullable': true},
      'listing_type': {'type': 'STRING', 'nullable': true},
      'min_price': {'type': 'NUMBER', 'nullable': true},
      'max_price': {'type': 'NUMBER', 'nullable': true},
      'currency': {'type': 'STRING', 'nullable': true},
      'bedrooms': {'type': 'INTEGER', 'nullable': true},
      'bathrooms': {'type': 'INTEGER', 'nullable': true},
      'furnished': {'type': 'BOOLEAN', 'nullable': true},
      'min_area': {'type': 'NUMBER', 'nullable': true},
      'max_area': {'type': 'NUMBER', 'nullable': true},
      'amenities': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'keywords': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'sort_by': {'type': 'STRING', 'nullable': true},
      'unsupported_filters': {
        'type': 'ARRAY',
        'items': {'type': 'STRING'},
      },
      'clarification_question': {'type': 'STRING', 'nullable': true},
    },
    'required': [
      'intent',
      'location_terms',
      'amenities',
      'keywords',
      'unsupported_filters',
    ],
  };

  @override
  Future<SmartSearchCriteriaModel> parseNaturalLanguageQuery(
    String query,
  ) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      throw const ValidationException(
        message: 'Please enter a property search description.',
      );
    }

    final requestKey = trimmed.replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
    final pending = _pendingRequests[requestKey];
    if (pending != null) return pending;

    final request = _parseQuery(trimmed);
    _pendingRequests[requestKey] = request;
    try {
      return await request;
    } finally {
      if (identical(_pendingRequests[requestKey], request)) {
        _pendingRequests.remove(requestKey);
      }
    }
  }

  Future<SmartSearchCriteriaModel> _parseQuery(String trimmed) async {
    if (!_config.isConfigured) {
      throw const ValidationException(
        message: 'AI Smart Search is not configured. Please provide GEMINI_API_KEY in .env.',
      );
    }

    final payload = jsonEncode({
      'systemInstruction': {
        'parts': [
          {'text': _systemPrompt},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': [
            {'text': trimmed},
          ],
        },
      ],
      'generationConfig': {
        'temperature': 0.1,
        'responseMimeType': 'application/json',
        'responseSchema': _responseSchema,
      },
    });

    final response = await _postWithFallback(payload);
    return _extractAndValidateCriteria(response);
  }

  Future<http.Response> _postWithFallback(String payload) async {
    final primaryResponse = await _sendWithRateLimitRetry(
      _config.generateContentUri(),
      payload,
    );
    final fallbackModel = _config.fallbackModel?.trim();
    if (primaryResponse.statusCode == 503 &&
        fallbackModel != null &&
        fallbackModel.isNotEmpty &&
        fallbackModel != _config.model.trim()) {
      return _sendWithRateLimitRetry(
        _config.generateContentUri(fallbackModel),
        payload,
      );
    }
    return primaryResponse;
  }

  Future<http.Response> _sendWithRateLimitRetry(Uri uri, String payload) async {
    for (var attempt = 0; ; attempt++) {
      final response = await _sendRequest(uri, payload);
      if (response.statusCode != 429 ||
          attempt >= _maxRateLimitRetries ||
          _isQuotaExhausted(response)) {
        return response;
      }

      final delay = _retryDelay(response, attempt);
      if (delay > _maxRetryWait) return response;
      await _wait(delay);
    }
  }

  bool _isQuotaExhausted(http.Response response) {
    final body = response.body.toLowerCase();
    return body.contains('quota') ||
        body.contains('billing') ||
        body.contains('daily limit');
  }

  Duration _retryDelay(http.Response response, int attempt) {
    final retryAfter = response.headers['retry-after'];
    if (retryAfter != null) {
      final seconds = int.tryParse(retryAfter.trim());
      if (seconds != null) return Duration(seconds: seconds);
      try {
        final retryAt = HttpDate.parse(retryAfter);
        final wait = retryAt.difference(DateTime.now());
        return wait.isNegative ? Duration.zero : wait;
      } on FormatException {
        // Fall back to exponential backoff if the header is malformed.
      }
    }

    final baseMilliseconds = 250 * (1 << attempt);
    final jitterMilliseconds = (baseMilliseconds * _random()).round();
    return Duration(milliseconds: baseMilliseconds + jitterMilliseconds);
  }

  Future<http.Response> _sendRequest(Uri uri, String payload) async {
    try {
      return await _client
          .post(
            uri,
            headers: {
              'Content-Type': 'application/json',
              'X-goog-api-key': _config.apiKey,
            },
            body: payload,
          )
          .timeout(_config.timeout);
    } on TimeoutException {
      throw const NetworkException(
        message: 'AI Smart Search timed out. Please try again.',
      );
    } on SocketException {
      throw const NetworkException(
        message: 'No internet connection. Unable to reach AI Smart Search.',
      );
    } on http.ClientException {
      throw const NetworkException(
        message: 'Network error while contacting AI Smart Search.',
      );
    }
  }

  SmartSearchCriteriaModel _extractAndValidateCriteria(http.Response response) {
    final statusCode = response.statusCode;
    if (statusCode < 200 || statusCode >= 300) {
      throw _mapHttpError(response);
    }

    if (response.body.trim().isEmpty) {
      throw const ServerException(
        message: 'AI Smart Search returned an empty response.',
      );
    }

    final dynamic decodedBody;
    try {
      decodedBody = jsonDecode(response.body);
    } on FormatException {
      throw const ServerException(
        message: 'AI Smart Search returned an unreadable response.',
      );
    }

    if (decodedBody is! Map<String, dynamic>) {
      throw const ServerException(
        message: 'AI Smart Search returned an unexpected response structure.',
      );
    }

    final candidates = decodedBody['candidates'];
    if (candidates is! List || candidates.isEmpty) {
      throw const ServerException(
        message: 'Could not interpret that query. Please try rephrasing.',
      );
    }

    final firstCandidate = candidates.first;
    if (firstCandidate is! Map<String, dynamic>) {
      throw const ServerException(
        message: 'AI Smart Search returned an invalid candidate payload.',
      );
    }

    final finishReason = firstCandidate['finishReason'] as String?;
    if (finishReason == 'SAFETY' ||
        finishReason == 'RECITATION' ||
        finishReason == 'BLOCKLIST') {
      throw const ServerException(
        message: 'Could not process that search query. Please rephrase it.',
      );
    }

    final content = firstCandidate['content'];
    final parts = content is Map<String, dynamic> ? content['parts'] : null;
    if (parts is! List || parts.isEmpty) {
      throw const ServerException(
        message: 'AI Smart Search returned no search filters.',
      );
    }

    final textBuffer = StringBuffer();
    for (final part in parts) {
      if (part is Map<String, dynamic> && part['text'] is String) {
        textBuffer.write(part['text'] as String);
      }
    }

    final rawText = textBuffer.toString().trim();
    if (rawText.isEmpty) {
      throw const ServerException(
        message: 'AI Smart Search returned empty filter content.',
      );
    }

    return SmartSearchCriteriaModel.parseJsonString(rawText);
  }

  ServerException _mapHttpError(http.Response response) {
    final statusCode = response.statusCode;
    return switch (statusCode) {
      400 => const ServerException(
        statusCode: 400,
        message:
            'AI Smart Search request was rejected. Please simplify your query.',
      ),
      401 || 403 => ServerException(
        statusCode: statusCode,
        message:
            'AI Smart Search authorization failed. Check your Gemini API key.',
      ),
      429 when _isQuotaExhausted(response) => const ServerException(
        statusCode: 429,
        message: 'AI Smart Search quota is exhausted. Please try again later.',
      ),
      429 => const ServerException(
        statusCode: 429,
        message: 'AI Smart Search rate limit reached. Please wait a moment and try again.',
      ),
      500 || 502 || 503 || 504 => ServerException(
        statusCode: statusCode,
        message: 'AI Smart Search service is temporarily unavailable. Please try again.',
      ),
      _ => ServerException(
        statusCode: statusCode,
        message: 'AI Smart Search failed (HTTP $statusCode). Please try again.',
      ),
    };
  }
}
