import 'dart:convert';

import '../../../../core/errors/exceptions.dart';
import '../../domain/entities/smart_search_criteria.dart';

class SmartSearchCriteriaModel extends SmartSearchCriteria {
  const SmartSearchCriteriaModel({
    super.intent,
    super.city,
    super.district,
    super.locationTerms,
    super.propertyType,
    super.listingType,
    super.minPrice,
    super.maxPrice,
    super.bedrooms,
    super.bathrooms,
    super.furnished,
    super.minArea,
    super.maxArea,
    super.amenities,
    super.keywords,
    super.sortBy,
    super.unsupportedFilters,
    super.clarificationQuestion,
  });

  static const Map<String, String> _propertyTypeAliases = {
    'apartment': 'apartment',
    'apartments': 'apartment',
    'flat': 'apartment',
    'condo': 'apartment',
    'شقة': 'apartment',
    'شقه': 'apartment',
    'شقق': 'apartment',
    'villa': 'villa',
    'villas': 'villa',
    'فيلا': 'villa',
    'فيلات': 'villa',
    'house': 'house',
    'home': 'house',
    'منزل': 'house',
    'بيت': 'house',
    'دار': 'house',
    'office': 'office',
    'offices': 'office',
    'مكتب': 'office',
    'مكاتب': 'office',
    'studio': 'studio',
    'استوديو': 'studio',
    'ستوديو': 'studio',
    'commercial': 'commercial',
    'shop': 'commercial',
    'store': 'commercial',
    'retail': 'commercial',
    'تجاري': 'commercial',
    'محل': 'commercial',
    'townhouse': 'townhouse',
    'تاون هاوس': 'townhouse',
    'تاون': 'townhouse',
    'penthouse': 'penthouse',
    'بنتهاوس': 'penthouse',
    'land': 'land',
    'plot': 'land',
    'أرض': 'land',
    'ارض': 'land',
    'chalet': 'chalet',
    'cabin': 'chalet',
    'شاليه': 'chalet',
  };

  static const Map<String, String> _listingTypeAliases = {
    'sale': 'sale',
    'for_sale': 'sale',
    'for sale': 'sale',
    'buy': 'sale',
    'purchase': 'sale',
    'بيع': 'sale',
    'للبيع': 'sale',
    'شراء': 'sale',
    'rent': 'rent',
    'for_rent': 'rent',
    'for rent': 'rent',
    'rental': 'rent',
    'lease': 'rent',
    'إيجار': 'rent',
    'ايجار': 'rent',
    'للإيجار': 'rent',
    'للايجار': 'rent',
  };

  static const Map<String, String> _amenityAliases = {
    'wifi': 'WiFi',
    'wi-fi': 'WiFi',
    'internet': 'WiFi',
    'واي فاي': 'WiFi',
    'انترنت': 'WiFi',
    'إنترنت': 'WiFi',
    'parking': 'Parking',
    'garage': 'Parking',
    'جراج': 'Parking',
    'موقف': 'Parking',
    'باركنج': 'Parking',
    'air conditioning': 'Air Conditioning',
    'ac': 'Air Conditioning',
    'a/c': 'Air Conditioning',
    'تكييف': 'Air Conditioning',
    'مكيف': 'Air Conditioning',
    'elevator': 'Elevator',
    'lift': 'Elevator',
    'اسانسير': 'Elevator',
    'أسانسير': 'Elevator',
    'مصعد': 'Elevator',
    'swimming pool': 'Swimming Pool',
    'pool': 'Swimming Pool',
    'حمام سباحة': 'Swimming Pool',
    'حمام سباحه': 'Swimming Pool',
    'مسبح': 'Swimming Pool',
    'garden': 'Garden',
    'yard': 'Garden',
    'حديقة': 'Garden',
    'حديقه': 'Garden',
    'جنينه': 'Garden',
    'جنينة': 'Garden',
    'gym': 'Gym',
    'fitness': 'Gym',
    'جيم': 'Gym',
    'نادي رياضي': 'Gym',
    'security': 'Security',
    'guard': 'Security',
    'امن': 'Security',
    'أمن': 'Security',
    'حراسة': 'Security',
    'حراسه': 'Security',
    'balcony': 'Balcony',
    'terrace': 'Balcony',
    'بلكونة': 'Balcony',
    'بلكونه': 'Balcony',
    'تراس': 'Balcony',
  };

  static SmartSearchCriteriaModel parseJsonString(String raw) {
    final cleaned = raw
        .trim()
        .replaceFirst(RegExp(r'^```(?:json)?\s*', caseSensitive: false), '')
        .replaceFirst(RegExp(r'\s*```$'), '')
        .trim();

    if (cleaned.isEmpty) {
      throw const ServerException(
        message: 'AI returned an empty response. Please try again.',
      );
    }

    final dynamic decoded;
    try {
      decoded = jsonDecode(cleaned);
    } on FormatException {
      throw const ServerException(
        message: 'AI returned an invalid response format. Please try again.',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const ServerException(
        message: 'AI response did not match the expected search structure.',
      );
    }

    return SmartSearchCriteriaModel.fromJson(decoded);
  }

  factory SmartSearchCriteriaModel.fromJson(Map<String, dynamic> json) {
    final unsupported = _readStringList(json['unsupported_filters']);

    final rawIntent = _readString(json['intent'])?.toLowerCase();
    final intent = SmartSearchCriteria.supportedIntents.contains(rawIntent)
        ? rawIntent!
        : 'property_search';

    final city = _readString(json['city']);
    final district = _readString(json['district']);
    final locationTerms = _dedupeStrings([
      ..._readStringList(json['location_terms']),
      ?city,
      ?district,
    ]);

    String? propertyType;
    final rawPropertyType = _readString(json['property_type'])?.toLowerCase();
    if (rawPropertyType != null) {
      final mapped =
          _propertyTypeAliases[rawPropertyType] ??
          (SmartSearchCriteria.supportedPropertyTypes.contains(rawPropertyType)
              ? rawPropertyType
              : null);
      if (mapped != null) {
        propertyType = mapped;
      } else {
        unsupported.add('Property type: $rawPropertyType');
      }
    }

    String? listingType;
    final rawListingType = _readString(json['listing_type'])?.toLowerCase();
    if (rawListingType != null) {
      final mapped =
          _listingTypeAliases[rawListingType] ??
          (SmartSearchCriteria.supportedListingTypes.contains(rawListingType)
              ? rawListingType
              : null);
      if (mapped != null) {
        listingType = mapped;
      } else {
        unsupported.add('Listing type: $rawListingType');
      }
    }

    final minPrice = _readNonNegativeDouble(
      json['min_price'],
      fieldName: 'minimum price',
    );
    final maxPrice = _readNonNegativeDouble(
      json['max_price'],
      fieldName: 'maximum price',
    );
    if (minPrice != null && maxPrice != null && minPrice > maxPrice) {
      throw const ValidationException(
        message: 'Minimum price cannot exceed maximum price.',
      );
    }

    final minArea = _readNonNegativeDouble(
      json['min_area'],
      fieldName: 'minimum area',
    );
    final maxArea = _readNonNegativeDouble(
      json['max_area'],
      fieldName: 'maximum area',
    );
    if (minArea != null && maxArea != null && minArea > maxArea) {
      throw const ValidationException(
        message: 'Minimum area cannot exceed maximum area.',
      );
    }

    final bedrooms = _readRoomCount(json['bedrooms'], fieldName: 'bedrooms');
    final bathrooms = _readRoomCount(json['bathrooms'], fieldName: 'bathrooms');
    final furnished = _readBool(json['furnished']);

    final rawCurrency = _readString(json['currency'])?.toUpperCase();
    if (rawCurrency != null && rawCurrency != 'EGP') {
      unsupported.add('Currency conversion ($rawCurrency to EGP)');
    }

    final amenities = _dedupeStrings(
      _readStringList(json['amenities']).map(
        (item) => _amenityAliases[item.toLowerCase()] ?? item,
      ),
    );

    final excludedKeywordNorms = {
      if (city != null) city.toLowerCase(),
      if (district != null) district.toLowerCase(),
      if (propertyType != null) propertyType.toLowerCase(),
      if (listingType != null) listingType.toLowerCase(),
      ...locationTerms.map((e) => e.toLowerCase()),
      ...amenities.map((e) => e.toLowerCase()),
    };

    final keywords = _dedupeStrings(
      _readStringList(json['keywords']).where(
        (kw) => !excludedKeywordNorms.contains(kw.toLowerCase()),
      ),
    );

    final rawSortBy = _readString(json['sort_by'])?.toLowerCase();
    final sortBy = SmartSearchCriteria.supportedSortOptions.contains(rawSortBy)
        ? rawSortBy
        : null;

    final clarificationQuestion = _readString(json['clarification_question']);

    return SmartSearchCriteriaModel(
      intent: intent,
      city: city,
      district: district,
      locationTerms: locationTerms,
      propertyType: propertyType,
      listingType: listingType,
      minPrice: minPrice,
      maxPrice: maxPrice,
      bedrooms: bedrooms,
      bathrooms: bathrooms,
      furnished: furnished,
      minArea: minArea,
      maxArea: maxArea,
      amenities: amenities,
      keywords: keywords,
      sortBy: sortBy,
      unsupportedFilters: _dedupeStrings(unsupported),
      clarificationQuestion: clarificationQuestion,
    );
  }

  static String? _readString(dynamic value) {
    if (value is! String) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  static List<String> _readStringList(dynamic value) {
    if (value is! List) return <String>[];
    return value
        .whereType<String>()
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();
  }

  static List<String> _dedupeStrings(Iterable<String> values) {
    final seen = <String>{};
    final result = <String>[];
    for (final value in values) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) continue;
      final key = trimmed.toLowerCase();
      if (seen.add(key)) {
        result.add(trimmed);
      }
    }
    return result;
  }

  static double? _readNonNegativeDouble(
    dynamic value, {
    required String fieldName,
  }) {
    if (value == null) return null;
    final double? parsed;
    if (value is num) {
      parsed = value.toDouble();
    } else if (value is String) {
      parsed = double.tryParse(value.trim());
    } else {
      parsed = null;
    }

    if (parsed == null || !parsed.isFinite || parsed < 0) {
      throw ValidationException(
        message: 'AI returned an invalid $fieldName value.',
      );
    }
    return parsed;
  }

  static int? _readRoomCount(dynamic value, {required String fieldName}) {
    if (value == null) return null;
    final int? parsed;
    if (value is int) {
      parsed = value;
    } else if (value is num) {
      if (!value.isFinite || value != value.roundToDouble()) {
        throw ValidationException(
          message: 'AI returned an invalid $fieldName count.',
        );
      }
      parsed = value.toInt();
    } else if (value is String) {
      parsed = int.tryParse(value.trim());
    } else {
      parsed = null;
    }

    if (parsed == null || parsed < 0 || parsed > 50) {
      throw ValidationException(
        message: 'AI returned an invalid $fieldName count.',
      );
    }
    return parsed;
  }

  static bool? _readBool(dynamic value) {
    if (value == null) return null;
    if (value is bool) return value;
    if (value is String) {
      final normalized = value.trim().toLowerCase();
      if (normalized == 'true') return true;
      if (normalized == 'false') return false;
    }
    return null;
  }
}
