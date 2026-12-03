import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../category/domain/entities/category_entity.dart';
import '../../../category/domain/repositories/category_repository.dart';
import '../../domain/entities/search_filter.dart';
import '../../domain/repositories/search_repository.dart';
import 'search_state.dart';

class SearchCubit extends Cubit<SearchState> {
  final SearchRepository _searchRepository;
  final CategoryRepository _categoryRepository;

  int _searchGeneration = 0;

  SearchCubit({
    required this._searchRepository,
    required this._categoryRepository,
  }) : super(const SearchState());

  Future<void> loadCategories() async {
    final result = await _categoryRepository.getCategories();
    if (isClosed) return;
    emit(
      state.copyWith(
        categories: result.data ?? const [],
        categoriesError: result.failure?.message,
        clearCategoriesError: result.failure == null,
      ),
    );
  }

  Future<void> search(
    SearchFilter filter, {
    bool preserveAiContext = false,
  }) async {
    if (!filter.hasSearchCriteria) {
      reset();
      return;
    }

    final generation = ++_searchGeneration;

    emit(
      state.copyWith(
        status: SearchStatus.loading,
        loadingPhase: SearchLoadingPhase.searchingProperties,
        filter: filter,
        isAiSearch: preserveAiContext ? state.isAiSearch : false,
        clearAiQuery: !preserveAiContext,
        unsupportedFilters: preserveAiContext
            ? state.unsupportedFilters
            : const [],
        clearClarificationMessage: true,
        clearFailure: true,
      ),
    );

    await _executeSearch(filter, generation: generation);
  }

  Future<void> smartSearch(String query) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      await search(_withQuery(state.filter, null));
      return;
    }
    if (state.status == SearchStatus.loading &&
        state.isAiSearch &&
        state.aiQuery == trimmedQuery) {
      return;
    }

    final generation = ++_searchGeneration;
    emit(
      state.copyWith(
        status: SearchStatus.loading,
        loadingPhase: SearchLoadingPhase.parsingAi,
        filter: const SearchFilter(),
        estates: const [],
        isAiSearch: true,
        aiQuery: trimmedQuery,
        unsupportedFilters: const [],
        clearClarificationMessage: true,
        clearFailure: true,
      ),
    );

    final parseResult = await _searchRepository.parseSmartQuery(trimmedQuery);
    if (isClosed || generation != _searchGeneration) return;

    if (parseResult.failure != null || parseResult.data == null) {
      emit(
        state.copyWith(
          status: SearchStatus.failure,
          loadingPhase: SearchLoadingPhase.none,
          failure: parseResult.failure,
          estates: const [],
          isAiSearch: true,
          aiQuery: trimmedQuery,
        ),
      );
      return;
    }

    final criteria = parseResult.data!;
    if (criteria.intent == 'out_of_scope' ||
        (criteria.intent == 'clarify' && !criteria.hasAnyFilter)) {
      emit(
        state.copyWith(
          status: SearchStatus.empty,
          loadingPhase: SearchLoadingPhase.none,
          filter: const SearchFilter(),
          estates: const [],
          isAiSearch: true,
          aiQuery: trimmedQuery,
          unsupportedFilters: criteria.unsupportedFilters,
          clarificationMessage: criteria.clarificationQuestion,
          clearFailure: true,
        ),
      );
      return;
    }

    final resolvedCategoryId = _resolveCategoryId(criteria.propertyType);
    final filter = criteria.toSearchFilter(
      resolvedCategoryId: resolvedCategoryId,
    );

    if (!filter.hasSearchCriteria) {
      emit(
        state.copyWith(
          status: SearchStatus.empty,
          loadingPhase: SearchLoadingPhase.none,
          filter: const SearchFilter(),
          estates: const [],
          isAiSearch: true,
          aiQuery: trimmedQuery,
          unsupportedFilters: criteria.unsupportedFilters,
          clarificationMessage: criteria.clarificationQuestion,
          clearFailure: true,
        ),
      );
      return;
    }

    emit(
      state.copyWith(
        status: SearchStatus.loading,
        loadingPhase: SearchLoadingPhase.searchingProperties,
        filter: filter,
        isAiSearch: true,
        aiQuery: trimmedQuery,
        unsupportedFilters: criteria.unsupportedFilters,
        clarificationMessage: criteria.clarificationQuestion,
        clearFailure: true,
      ),
    );

    await _executeSearch(filter, generation: generation);
  }

  Future<void> updateFilter(SearchFilter filter) =>
      search(filter, preserveAiContext: state.isAiSearch);

  Future<void> _executeSearch(
    SearchFilter filter, {
    required int generation,
  }) async {
    final result = await _searchRepository.search(filter);
    if (isClosed || generation != _searchGeneration) return;

    if (result.failure != null) {
      emit(
        state.copyWith(
          status: SearchStatus.failure,
          loadingPhase: SearchLoadingPhase.none,
          failure: result.failure,
          estates: const [],
        ),
      );
      return;
    }

    final estates = result.data ?? const [];
    emit(
      state.copyWith(
        status: estates.isEmpty ? SearchStatus.empty : SearchStatus.success,
        loadingPhase: SearchLoadingPhase.none,
        estates: estates,
        clearFailure: true,
      ),
    );
  }

  String? _resolveCategoryId(String? propertyType) {
    final normalized = propertyType?.trim().toLowerCase();
    if (normalized == null || normalized.isEmpty) return null;

    for (final CategoryEntity category in state.categories) {
      final idNorm = category.id.trim().toLowerCase();
      final nameNorm = category.name.trim().toLowerCase();
      if (idNorm == normalized ||
          nameNorm == normalized ||
          nameNorm.contains(normalized)) {
        return category.id;
      }
    }
    return normalized;
  }

  void reset() {
    _searchGeneration++;
    emit(
      state.copyWith(
        status: SearchStatus.initial,
        loadingPhase: SearchLoadingPhase.none,
        filter: const SearchFilter(),
        estates: const [],
        isAiSearch: false,
        clearAiQuery: true,
        unsupportedFilters: const [],
        clearClarificationMessage: true,
        clearFailure: true,
      ),
    );
  }

  Future<void> retry() {
    if (state.isAiSearch &&
        (state.aiQuery?.trim().isNotEmpty ?? false) &&
        !state.filter.hasSearchCriteria) {
      return smartSearch(state.aiQuery!);
    }
    return search(state.filter, preserveAiContext: state.isAiSearch);
  }

  SearchFilter _withQuery(SearchFilter filter, String? query) =>
      filter.copyWith(query: query, clearQuery: query == null);
}
