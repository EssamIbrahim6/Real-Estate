import 'package:equatable/equatable.dart';

import 'search_filter.dart';

class SmartSearchCriteria extends Equatable {
  static const Set<String> supportedIntents = {
    'property_search',
    'clarify',
    'out_of_scope',
  };

  static const Set<String> supportedPropertyTypes = {
    'apartment',
    'villa',
    'house',
    'office',
    'studio',
    'commercial',
    'townhouse',
    'penthouse',
    'land',
    'chalet',
  };

  static const Set<String> supportedListingTypes = {'sale', 'rent'};

  static const Set<String> supportedSortOptions = {
    'price_asc',
    'price_desc',
  };

  final String intent;
  final String? city;
  final String? district;
  final List<String> locationTerms;
  final String? propertyType;
  final String? listingType;
  final double? minPrice;
  final double? maxPrice;
  final int? bedrooms;
  final int? bathrooms;
  final bool? furnished;
  final double? minArea;
  final double? maxArea;
  final List<String> amenities;
  final List<String> keywords;
  final String? sortBy;
  final List<String> unsupportedFilters;
  final String? clarificationQuestion;

  const SmartSearchCriteria({
    this.intent = 'property_search',
    this.city,
    this.district,
    this.locationTerms = const [],
    this.propertyType,
    this.listingType,
    this.minPrice,
    this.maxPrice,
    this.bedrooms,
    this.bathrooms,
    this.furnished,
    this.minArea,
    this.maxArea,
    this.amenities = const [],
    this.keywords = const [],
    this.sortBy,
    this.unsupportedFilters = const [],
    this.clarificationQuestion,
  });

  bool get hasAnyFilter =>
      (city?.trim().isNotEmpty ?? false) ||
      (district?.trim().isNotEmpty ?? false) ||
      locationTerms.isNotEmpty ||
      (propertyType?.trim().isNotEmpty ?? false) ||
      (listingType?.trim().isNotEmpty ?? false) ||
      minPrice != null ||
      maxPrice != null ||
      bedrooms != null ||
      bathrooms != null ||
      furnished != null ||
      minArea != null ||
      maxArea != null ||
      amenities.isNotEmpty ||
      keywords.isNotEmpty;

  SearchFilter toSearchFilter({String? resolvedCategoryId}) {
    return SearchFilter(
      query: keywords.isNotEmpty ? keywords.join(' ') : null,
      categoryId: resolvedCategoryId ?? propertyType,
      city: city,
      district: district,
      locationTerms: locationTerms,
      minPrice: minPrice,
      maxPrice: maxPrice,
      bedrooms: bedrooms,
      bathrooms: bathrooms,
      isFurnished: furnished,
      listingType: listingType,
      isAvailable: true,
      minArea: minArea,
      maxArea: maxArea,
      amenities: amenities,
      sortBy: sortBy,
      useFlexibleLocationMatching: true,
    );
  }

  @override
  List<Object?> get props => [
    intent,
    city,
    district,
    locationTerms,
    propertyType,
    listingType,
    minPrice,
    maxPrice,
    bedrooms,
    bathrooms,
    furnished,
    minArea,
    maxArea,
    amenities,
    keywords,
    sortBy,
    unsupportedFilters,
    clarificationQuestion,
  ];
}
