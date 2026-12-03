import 'package:equatable/equatable.dart';

class SearchFilter extends Equatable {
  final String? query;
  final String? categoryId;
  final String? city;
  final String? district;
  final List<String> locationTerms;
  final double? minPrice;
  final double? maxPrice;
  final int? bedrooms;
  final int? bathrooms;
  final bool? isFurnished;
  final String? listingType;
  final bool? isAvailable;
  final double? minArea;
  final double? maxArea;
  final List<String> amenities;
  final String? sortBy;
  final bool useFlexibleLocationMatching;

  const SearchFilter({
    this.query,
    this.categoryId,
    this.city,
    this.district,
    this.locationTerms = const [],
    this.minPrice,
    this.maxPrice,
    this.bedrooms,
    this.bathrooms,
    this.isFurnished,
    this.listingType,
    this.isAvailable = true,
    this.minArea,
    this.maxArea,
    this.amenities = const [],
    this.sortBy,
    this.useFlexibleLocationMatching = false,
  });

  bool get hasSearchCriteria =>
      (query?.trim().isNotEmpty ?? false) ||
      (categoryId?.trim().isNotEmpty ?? false) ||
      (city?.trim().isNotEmpty ?? false) ||
      (district?.trim().isNotEmpty ?? false) ||
      locationTerms.isNotEmpty ||
      minPrice != null ||
      maxPrice != null ||
      bedrooms != null ||
      bathrooms != null ||
      isFurnished != null ||
      (listingType?.trim().isNotEmpty ?? false) ||
      minArea != null ||
      maxArea != null ||
      amenities.isNotEmpty ||
      isAvailable == false;

  bool get hasStructuredFilters =>
      (categoryId?.trim().isNotEmpty ?? false) ||
      (city?.trim().isNotEmpty ?? false) ||
      (district?.trim().isNotEmpty ?? false) ||
      minPrice != null ||
      maxPrice != null ||
      bedrooms != null ||
      bathrooms != null ||
      isFurnished != null ||
      (listingType?.trim().isNotEmpty ?? false) ||
      minArea != null ||
      maxArea != null ||
      amenities.isNotEmpty ||
      (sortBy?.trim().isNotEmpty ?? false);

  SearchFilter clearFilters() => SearchFilter(query: query, isAvailable: true);

  SearchFilter copyWith({
    String? query,
    bool clearQuery = false,
    String? categoryId,
    bool clearCategoryId = false,
    String? city,
    bool clearCity = false,
    String? district,
    bool clearDistrict = false,
    List<String>? locationTerms,
    double? minPrice,
    bool clearMinPrice = false,
    double? maxPrice,
    bool clearMaxPrice = false,
    int? bedrooms,
    bool clearBedrooms = false,
    int? bathrooms,
    bool clearBathrooms = false,
    bool? isFurnished,
    bool clearIsFurnished = false,
    String? listingType,
    bool clearListingType = false,
    bool? isAvailable,
    double? minArea,
    bool clearMinArea = false,
    double? maxArea,
    bool clearMaxArea = false,
    List<String>? amenities,
    String? sortBy,
    bool clearSortBy = false,
    bool? useFlexibleLocationMatching,
  }) {
    return SearchFilter(
      query: clearQuery ? null : query ?? this.query,
      categoryId: clearCategoryId ? null : categoryId ?? this.categoryId,
      city: clearCity ? null : city ?? this.city,
      district: clearDistrict ? null : district ?? this.district,
      locationTerms: locationTerms ?? this.locationTerms,
      minPrice: clearMinPrice ? null : minPrice ?? this.minPrice,
      maxPrice: clearMaxPrice ? null : maxPrice ?? this.maxPrice,
      bedrooms: clearBedrooms ? null : bedrooms ?? this.bedrooms,
      bathrooms: clearBathrooms ? null : bathrooms ?? this.bathrooms,
      isFurnished: clearIsFurnished ? null : isFurnished ?? this.isFurnished,
      listingType: clearListingType ? null : listingType ?? this.listingType,
      isAvailable: isAvailable ?? this.isAvailable,
      minArea: clearMinArea ? null : minArea ?? this.minArea,
      maxArea: clearMaxArea ? null : maxArea ?? this.maxArea,
      amenities: amenities ?? this.amenities,
      sortBy: clearSortBy ? null : sortBy ?? this.sortBy,
      useFlexibleLocationMatching:
          useFlexibleLocationMatching ?? this.useFlexibleLocationMatching,
    );
  }

  @override
  List<Object?> get props => [
    query,
    categoryId,
    city,
    district,
    locationTerms,
    minPrice,
    maxPrice,
    bedrooms,
    bathrooms,
    isFurnished,
    listingType,
    isAvailable,
    minArea,
    maxArea,
    amenities,
    sortBy,
    useFlexibleLocationMatching,
  ];
}
