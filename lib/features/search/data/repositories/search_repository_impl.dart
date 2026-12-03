import '../../../../core/errors/exceptions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/utils/typedefs.dart';
import '../../../estate/domain/entities/estate_entity.dart';
import '../../../estate/domain/repositories/estate_repository.dart';
import '../../domain/entities/search_filter.dart';
import '../../domain/entities/smart_search_criteria.dart';
import '../../domain/repositories/search_repository.dart';
import '../datasources/smart_search_ai_remote_data_source.dart';

class SearchRepositoryImpl implements SearchRepository {
  final EstateRepository _estateRepository;
  final SmartSearchAiRemoteDataSource? _aiDataSource;

  const SearchRepositoryImpl(
    this._estateRepository, {
    this._aiDataSource,
  });

  static const Map<String, List<String>> _locationAliasGroups = {
    'cairo': ['cairo', 'القاهرة', 'القاهره'],
    'new cairo': [
      'new cairo',
      'القاهرة الجديدة',
      'القاهره الجديده',
      'التجمع',
      'التجمع الخامس',
      'fifth settlement',
      '5th settlement',
    ],
    'nasr city': ['nasr city', 'مدينة نصر', 'مدينه نصر'],
    'maadi': ['maadi', 'المعادي', 'المعادى'],
    'zamalek': ['zamalek', 'الزمالك'],
    'heliopolis': ['heliopolis', 'مصر الجديدة', 'مصر الجديده', 'هليوبوليس'],
    'madinaty': ['madinaty', 'مدينتي', 'مدينتى'],
    'rehab': ['rehab', 'al rehab', 'الرحاب'],
    'new administrative capital': [
      'new administrative capital',
      'new capital',
      'العاصمة الإدارية',
      'العاصمه الاداريه',
    ],
    'giza': ['giza', 'الجيزة', 'الجيزه'],
    'sheikh zayed': ['sheikh zayed', 'el sheikh zayed', 'الشيخ زايد', 'زايد'],
    '6th of october': [
      '6th of october',
      '6 october',
      'october',
      '6 أكتوبر',
      '6 اكتوبر',
      'السادس من اكتوبر',
    ],
    'dokki': ['dokki', 'الدقي', 'الدقى'],
    'mohandessin': ['mohandessin', 'المهندسين'],
    'alexandria': [
      'alexandria',
      'alex',
      'الإسكندرية',
      'الاسكندرية',
      'اسكندرية',
      'الاسكندريه',
    ],
    'north coast': ['north coast', 'sahel', 'الساحل الشمالي', 'الساحل'],
    'ain sokhna': ['ain sokhna', 'sokhna', 'العين السخنة', 'السخنة'],
    'hurghada': ['hurghada', 'الغردقة', 'الغردقه'],
    'sharm el sheikh': ['sharm el sheikh', 'sharm', 'شرم الشيخ'],
    'new alamein': ['new alamein', 'alamein', 'العلمين الجديدة', 'العلمين'],
  };

  static const Map<String, List<String>> _amenityAliasGroups = {
    'swimming pool': ['swimming pool', 'pool', 'حمام سباحة', 'حمام سباحه', 'مسبح'],
    'parking': ['parking', 'garage', 'جراج', 'باركنج', 'موقف'],
    'air conditioning': ['air conditioning', 'ac', 'تكييف', 'مكيف'],
    'elevator': ['elevator', 'lift', 'اسانسير', 'أسانسير', 'مصعد'],
    'wifi': ['wifi', 'wi-fi', 'internet', 'واي فاي', 'انترنت'],
    'garden': ['garden', 'yard', 'حديقة', 'حديقه', 'جنينه', 'جنينة'],
    'gym': ['gym', 'fitness', 'جيم', 'نادي رياضي'],
    'security': ['security', 'guard', 'امن', 'أمن', 'حراسة', 'حراسه'],
    'balcony': ['balcony', 'terrace', 'بلكونة', 'بلكونه', 'تراس'],
  };

  @override
  ResultFuture<SmartSearchCriteria> parseSmartQuery(String query) async {
    final aiDataSource = _aiDataSource;
    if (aiDataSource == null) {
      return (
        failure: const ValidationFailure(
          message: 'AI Smart Search service is not configured.',
        ),
        data: null,
      );
    }

    try {
      final criteria = await aiDataSource.parseNaturalLanguageQuery(query);
      return (failure: null, data: criteria);
    } on ValidationException catch (e) {
      return (failure: ValidationFailure(message: e.message), data: null);
    } on NetworkException catch (e) {
      return (failure: NetworkFailure(message: e.message), data: null);
    } on ServerException catch (e) {
      return (
        failure: ServerFailure(message: e.message, statusCode: e.statusCode),
        data: null,
      );
    } catch (e) {
      return (failure: ServerFailure(message: e.toString()), data: null);
    }
  }

  @override
  ResultFuture<List<EstateEntity>> search(SearchFilter filter) async {
    // When AI search uses flexible bilingual/district matching, defer city
    // matching to client-side normalization so Arabic/English or district-level
    // Firestore records (e.g. "القاهرة" vs "Cairo" or "New Cairo") are not
    // excluded by a case-sensitive Firestore equality predicate.
    final firestoreCity = filter.useFlexibleLocationMatching
        ? null
        : _normalizeValue(filter.city);

    final result = await _estateRepository.getEstates(
      categoryId: _normalizeValue(filter.categoryId),
      city: firestoreCity,
      minPrice: filter.minPrice,
      maxPrice: filter.maxPrice,
      bedrooms: filter.bedrooms,
      bathrooms: filter.bathrooms,
      isFurnished: filter.isFurnished,
      listingType: _normalizeValue(filter.listingType),
      isAvailable: filter.isAvailable,
    );

    if (result.failure != null || result.data == null) {
      return (failure: result.failure, data: null);
    }

    final query = _normalizeSearchText(filter.query ?? '');
    final queryTerms = query.isEmpty ? const <String>[] : query.split(' ');

    var matches = result.data!.where((estate) {
      if (filter.minArea != null && estate.area < filter.minArea!) {
        return false;
      }
      if (filter.maxArea != null && estate.area > filter.maxArea!) {
        return false;
      }

      if (filter.useFlexibleLocationMatching &&
          !_matchesFlexibleLocation(estate, filter)) {
        return false;
      } else if (!filter.useFlexibleLocationMatching &&
          (filter.district?.trim().isNotEmpty ?? false) &&
          !_matchesLocationTerm(estate, filter.district!)) {
        return false;
      }

      if (filter.amenities.isNotEmpty &&
          !_matchesAmenities(estate, filter.amenities)) {
        return false;
      }

      if (queryTerms.isNotEmpty) {
        final searchableText = _normalizeSearchText(
          [
            estate.title,
            estate.titleEn ?? '',
            estate.titleAr ?? '',
            estate.description,
            estate.descriptionEn ?? '',
            estate.descriptionAr ?? '',
            estate.location.city,
            estate.location.cityEn ?? '',
            estate.location.cityAr ?? '',
            estate.location.address,
            estate.location.addressEn ?? '',
            estate.location.addressAr ?? '',
            ...estate.amenities,
          ].join(' '),
        );

        if (!queryTerms.every(searchableText.contains)) {
          return false;
        }
      }

      return true;
    }).toList();

    if (filter.sortBy == 'price_asc') {
      matches.sort((a, b) => a.price.compareTo(b.price));
    } else if (filter.sortBy == 'price_desc') {
      matches.sort((a, b) => b.price.compareTo(a.price));
    }

    return (failure: null, data: matches);
  }

  bool _matchesFlexibleLocation(EstateEntity estate, SearchFilter filter) {
    final district = _normalizeValue(filter.district);
    final city = _normalizeValue(filter.city);

    if (district != null) {
      final districtCandidates = _expandLocationAliases([
        district,
        ...filter.locationTerms.where(
          (term) => _normalizeSearchText(term) != _normalizeSearchText(city ?? ''),
        ),
      ]);
      if (_estateLocationMatchesAny(estate, districtCandidates)) {
        return true;
      }
      // If user requested a specific district, do not silently broaden to the
      // whole city unless no district aliases matched at all? Wait: matching
      // strict district prevents false positives across unrelated districts.
      return false;
    }

    if (city != null || filter.locationTerms.isNotEmpty) {
      final cityCandidates = _expandLocationAliases([
        ?city,
        ...filter.locationTerms,
      ]);
      return _estateLocationMatchesAny(estate, cityCandidates);
    }

    return true;
  }

  bool _matchesLocationTerm(EstateEntity estate, String term) {
    final candidates = _expandLocationAliases([term]);
    return _estateLocationMatchesAny(estate, candidates);
  }

  bool _estateLocationMatchesAny(
    EstateEntity estate,
    List<String> normalizedCandidates,
  ) {
    final locationText = _normalizeSearchText(
      [
        estate.location.city,
        estate.location.cityEn ?? '',
        estate.location.cityAr ?? '',
        estate.location.address,
        estate.location.addressEn ?? '',
        estate.location.addressAr ?? '',
      ].join(' '),
    );
    if (locationText.isEmpty) return false;
    return normalizedCandidates.any(
      (candidate) => candidate.isNotEmpty && locationText.contains(candidate),
    );
  }

  List<String> _expandLocationAliases(Iterable<String> rawTerms) {
    final expanded = <String>{};
    for (final raw in rawTerms) {
      final norm = _normalizeSearchText(raw);
      if (norm.isEmpty) continue;
      expanded.add(norm);
      for (final group in _locationAliasGroups.values) {
        final normGroup = group.map(_normalizeSearchText).toList();
        if (normGroup.contains(norm)) {
          expanded.addAll(normGroup);
        }
      }
    }
    return expanded.toList();
  }

  bool _matchesAmenities(EstateEntity estate, List<String> requiredAmenities) {
    final amenityCorpus = _normalizeSearchText(
      [
        ...estate.amenities,
        estate.title,
        estate.titleEn ?? '',
        estate.titleAr ?? '',
        estate.description,
        estate.descriptionEn ?? '',
        estate.descriptionAr ?? '',
      ].join(' '),
    );
    if (amenityCorpus.isEmpty) return false;

    for (final required in requiredAmenities) {
      final normRequired = _normalizeSearchText(required);
      if (normRequired.isEmpty) continue;

      final candidates = <String>{normRequired};
      for (final group in _amenityAliasGroups.values) {
        final normGroup = group.map(_normalizeSearchText).toSet();
        if (normGroup.contains(normRequired)) {
          candidates.addAll(normGroup);
        }
      }

      if (!candidates.any(amenityCorpus.contains)) {
        return false;
      }
    }
    return true;
  }

  String? _normalizeValue(String? value) {
    final trimmed = value?.trim();
    return trimmed == null || trimmed.isEmpty ? null : trimmed;
  }

  String _normalizeSearchText(String value) {
    return value
        .toLowerCase()
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll(RegExp(r'[\u0300-\u036f]'), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
