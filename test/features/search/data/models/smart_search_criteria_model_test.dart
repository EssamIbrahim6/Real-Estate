import 'package:flutter_test/flutter_test.dart';
import 'package:real_estate_app/core/errors/exceptions.dart';
import 'package:real_estate_app/features/search/data/models/smart_search_criteria_model.dart';

void main() {
  group('SmartSearchCriteriaModel', () {
    test('parses valid structured JSON and strips markdown fences', () {
      const raw = '''
```json
{
  "intent": "property_search",
  "city": "Cairo",
  "district": "New Cairo",
  "location_terms": ["New Cairo", "القاهرة الجديدة"],
  "property_type": "شقة",
  "listing_type": "للبيع",
  "min_price": 1000000,
  "max_price": 3000000,
  "currency": "EGP",
  "bedrooms": 3,
  "bathrooms": 2,
  "furnished": true,
  "amenities": ["حمام سباحة", "Parking", "New Cairo"],
  "keywords": ["duplex", "Cairo", "New Cairo", "Swimming Pool"],
  "sort_by": "price_asc",
  "unsupported_filters": ["installment plan"],
  "clarification_question": null
}
```
''';

      final criteria = SmartSearchCriteriaModel.parseJsonString(raw);

      expect(criteria.intent, 'property_search');
      expect(criteria.city, 'Cairo');
      expect(criteria.district, 'New Cairo');
      expect(criteria.locationTerms, containsAll(['New Cairo', 'القاهرة الجديدة', 'Cairo']));
      expect(criteria.propertyType, 'apartment');
      expect(criteria.listingType, 'sale');
      expect(criteria.minPrice, 1000000);
      expect(criteria.maxPrice, 3000000);
      expect(criteria.bedrooms, 3);
      expect(criteria.bathrooms, 2);
      expect(criteria.furnished, isTrue);
      expect(criteria.amenities, containsAll(['Swimming Pool', 'Parking']));
      expect(criteria.keywords, ['duplex']);
      expect(criteria.sortBy, 'price_asc');
      expect(criteria.unsupportedFilters, ['installment plan']);
    });

    test('maps unknown property type and non-EGP currency to unsupportedFilters', () {
      const raw = '''
{
  "intent": "property_search",
  "property_type": "castle",
  "currency": "USD",
  "location_terms": [],
  "amenities": [],
  "keywords": [],
  "unsupported_filters": []
}
''';

      final criteria = SmartSearchCriteriaModel.parseJsonString(raw);

      expect(criteria.propertyType, isNull);
      expect(
        criteria.unsupportedFilters,
        containsAll(['Property type: castle', 'Currency conversion (USD to EGP)']),
      );
    });

    test('throws ValidationException when min_price exceeds max_price', () {
      const raw = '''
{
  "intent": "property_search",
  "min_price": 5000000,
  "max_price": 2000000,
  "location_terms": [],
  "amenities": [],
  "keywords": [],
  "unsupported_filters": []
}
''';

      expect(
        () => SmartSearchCriteriaModel.parseJsonString(raw),
        throwsA(isA<ValidationException>()),
      );
    });

    test('throws ValidationException on negative prices or invalid room count', () {
      expect(
        () => SmartSearchCriteriaModel.parseJsonString(
          '{"intent":"property_search","max_price":-100,"location_terms":[],"amenities":[],"keywords":[],"unsupported_filters":[]}',
        ),
        throwsA(isA<ValidationException>()),
      );

      expect(
        () => SmartSearchCriteriaModel.parseJsonString(
          '{"intent":"property_search","bedrooms":999,"location_terms":[],"amenities":[],"keywords":[],"unsupported_filters":[]}',
        ),
        throwsA(isA<ValidationException>()),
      );
    });

    test('throws ServerException on invalid or empty JSON', () {
      expect(
        () => SmartSearchCriteriaModel.parseJsonString('not-json'),
        throwsA(isA<ServerException>()),
      );
      expect(
        () => SmartSearchCriteriaModel.parseJsonString('   '),
        throwsA(isA<ServerException>()),
      );
    });
  });
}
