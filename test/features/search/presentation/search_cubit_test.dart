import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:real_estate_app/core/errors/failures.dart';
import 'package:real_estate_app/core/utils/typedefs.dart';
import 'package:real_estate_app/features/category/domain/entities/category_entity.dart';
import 'package:real_estate_app/features/category/domain/repositories/category_repository.dart';
import 'package:real_estate_app/features/estate/domain/entities/estate_entity.dart';
import 'package:real_estate_app/features/search/domain/entities/search_filter.dart';
import 'package:real_estate_app/features/search/domain/entities/smart_search_criteria.dart';
import 'package:real_estate_app/features/search/domain/repositories/search_repository.dart';
import 'package:real_estate_app/features/search/presentation/cubit/search_cubit.dart';
import 'package:real_estate_app/features/search/presentation/cubit/search_state.dart';

void main() {
  test(
    'skips empty filters and resets completed searches to initial',
    () async {
      final repository = _RecordingSearchRepository();
      final cubit = SearchCubit(
        searchRepository: repository,
        categoryRepository: _FakeCategoryRepository(),
      );
      addTearDown(cubit.close);

      await cubit.search(const SearchFilter());
      expect(repository.filters, isEmpty);
      expect(cubit.state.status, SearchStatus.initial);

      await cubit.search(const SearchFilter(city: 'Cairo'));
      expect(repository.filters, hasLength(1));
      expect(repository.filters.single.city, 'Cairo');
      expect(cubit.state.status, SearchStatus.empty);

      cubit.reset();
      expect(cubit.state.status, SearchStatus.initial);
      expect(cubit.state.filter, const SearchFilter());
      expect(cubit.state.estates, isEmpty);
    },
  );

  test('ignores results from an older search that finishes last', () async {
    final repository = _ControlledSearchRepository();
    final cubit = SearchCubit(
      searchRepository: repository,
      categoryRepository: _FakeCategoryRepository(),
    );
    addTearDown(cubit.close);

    final oldSearch = cubit.search(const SearchFilter(query: 'older'));
    final newSearch = cubit.search(const SearchFilter(query: 'newer'));

    repository.results[1].complete((failure: null, data: [_estate('newer')]));
    await newSearch;
    repository.results[0].complete((failure: null, data: [_estate('older')]));
    await oldSearch;

    expect(cubit.state.status, SearchStatus.success);
    expect(cubit.state.filter.query, 'newer');
    expect(cubit.state.estates.single.id, 'newer');
  });

  test('smartSearch parses natural language, resolves category, and preserves unsupported filters', () async {
    final repository = _RecordingSearchRepository(
      parseResult: (
        failure: null,
        data: const SmartSearchCriteria(
          intent: 'property_search',
          city: 'Cairo',
          district: 'New Cairo',
          locationTerms: ['New Cairo', 'القاهرة الجديدة'],
          propertyType: 'apartment',
          maxPrice: 3000000,
          bedrooms: 3,
          unsupportedFilters: ['installment plan'],
        ),
      ),
      searchResults: [_estate('real-1')],
    );
    final cubit = SearchCubit(
      searchRepository: repository,
      categoryRepository: _FakeCategoryRepository(
        categories: const [CategoryEntity(id: 'cat_apt', name: 'Apartment')],
      ),
    );
    addTearDown(cubit.close);

    await cubit.loadCategories();
    await cubit.smartSearch(
      'عايز شقة في القاهرة الجديدة أقل من 3 مليون فيها 3 غرف بالتقسيط',
    );

    expect(cubit.state.status, SearchStatus.success);
    expect(cubit.state.isAiSearch, isTrue);
    expect(cubit.state.filter.categoryId, 'cat_apt');
    expect(cubit.state.filter.city, 'Cairo');
    expect(cubit.state.filter.district, 'New Cairo');
    expect(cubit.state.filter.maxPrice, 3000000);
    expect(cubit.state.filter.bedrooms, 3);
    expect(cubit.state.filter.query, isNull);
    expect(cubit.state.filter.useFlexibleLocationMatching, isTrue);
    expect(cubit.state.unsupportedFilters, ['installment plan']);
    expect(cubit.state.estates.single.id, 'real-1');
  });

  test(
    'coalesces repeated in-progress AI submissions for the same query',
    () async {
      final repository = _ControlledAiSearchRepository();
      final cubit = SearchCubit(
        searchRepository: repository,
        categoryRepository: _FakeCategoryRepository(),
      );
      addTearDown(cubit.close);

      final first = cubit.smartSearch('apartment in Cairo');
      final duplicate = cubit.smartSearch('apartment in Cairo');
      expect(repository.parseCalls, 1);

      repository.parseResult.complete((
        failure: null,
        data: const SmartSearchCriteria(city: 'Cairo'),
      ));
      await Future.wait([first, duplicate]);

      expect(repository.filters, hasLength(1));
    },
  );

  test('smartSearch emits failure on AI error and supports retry', () async {
    final repository = _RecordingSearchRepository(
      parseResult: (
        failure: const ServerFailure(message: 'Rate limit exceeded'),
        data: null,
      ),
    );
    final cubit = SearchCubit(
      searchRepository: repository,
      categoryRepository: _FakeCategoryRepository(),
    );
    addTearDown(cubit.close);

    await cubit.smartSearch('شقة في المعادي');

    expect(cubit.state.status, SearchStatus.failure);
    expect(cubit.state.failure?.message, 'Rate limit exceeded');

    repository.parseResult = (
      failure: null,
      data: const SmartSearchCriteria(city: 'Cairo', district: 'Maadi'),
    );
    repository.searchResults = [_estate('maadi-1')];

    await cubit.retry();

    expect(cubit.state.status, SearchStatus.success);
    expect(cubit.state.estates.single.id, 'maadi-1');
  });
}

class _RecordingSearchRepository implements SearchRepository {
  final List<SearchFilter> filters = [];
  ({Failure? failure, SmartSearchCriteria? data}) parseResult;
  List<EstateEntity> searchResults;

  _RecordingSearchRepository({
    this.parseResult = (failure: null, data: const SmartSearchCriteria()),
    this.searchResults = const <EstateEntity>[],
  });

  @override
  ResultFuture<SmartSearchCriteria> parseSmartQuery(String query) async =>
      parseResult;

  @override
  ResultFuture<List<EstateEntity>> search(SearchFilter filter) async {
    filters.add(filter);
    return (failure: null, data: searchResults);
  }
}

class _ControlledSearchRepository implements SearchRepository {
  final results = <Completer<({Failure? failure, List<EstateEntity>? data})>>[];

  @override
  ResultFuture<SmartSearchCriteria> parseSmartQuery(String query) async =>
      (failure: null, data: const SmartSearchCriteria());

  @override
  ResultFuture<List<EstateEntity>> search(SearchFilter filter) {
    final result = Completer<({Failure? failure, List<EstateEntity>? data})>();
    results.add(result);
    return result.future;
  }
}

class _ControlledAiSearchRepository implements SearchRepository {
  final parseResult =
      Completer<({Failure? failure, SmartSearchCriteria? data})>();
  int parseCalls = 0;
  final filters = <SearchFilter>[];

  @override
  ResultFuture<SmartSearchCriteria> parseSmartQuery(String query) {
    parseCalls++;
    return parseResult.future;
  }

  @override
  ResultFuture<List<EstateEntity>> search(SearchFilter filter) async {
    filters.add(filter);
    return (failure: null, data: const <EstateEntity>[]);
  }
}

class _FakeCategoryRepository implements CategoryRepository {
  final List<CategoryEntity> categories;

  _FakeCategoryRepository({this.categories = const <CategoryEntity>[]});

  @override
  ResultFuture<List<CategoryEntity>> getCategories() async =>
      (failure: null, data: categories);

  @override
  ResultFuture<CategoryEntity> getCategoryById(String id) async =>
      (failure: null, data: null);
}

EstateEntity _estate(String id) => EstateEntity(
  id: id,
  title: id,
  description: '',
  price: 0,
  listingType: 'rent',
  categoryId: 'category',
  agentId: 'agent',
  location: const EstateLocationEntity(
    address: '',
    city: '',
    latitude: 0,
    longitude: 0,
  ),
  coverImage: '',
  images: const [],
  bedrooms: 0,
  bathrooms: 0,
  area: 0,
  isFurnished: false,
  amenities: const [],
  rating: 0,
  reviewCount: 0,
  isFeatured: false,
  isAvailable: true,
  status: 'active',
);
