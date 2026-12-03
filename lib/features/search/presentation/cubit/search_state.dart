import 'package:equatable/equatable.dart';

import '../../../../core/errors/failures.dart';
import '../../../category/domain/entities/category_entity.dart';
import '../../../estate/domain/entities/estate_entity.dart';
import '../../domain/entities/search_filter.dart';

enum SearchStatus { initial, loading, success, empty, failure }

enum SearchLoadingPhase { none, parsingAi, searchingProperties }

class SearchState extends Equatable {
  final SearchStatus status;
  final SearchLoadingPhase loadingPhase;
  final SearchFilter filter;
  final List<EstateEntity> estates;
  final List<CategoryEntity> categories;
  final Failure? failure;
  final String? categoriesError;
  final bool isAiSearch;
  final String? aiQuery;
  final List<String> unsupportedFilters;
  final String? clarificationMessage;

  const SearchState({
    this.status = SearchStatus.initial,
    this.loadingPhase = SearchLoadingPhase.none,
    this.filter = const SearchFilter(),
    this.estates = const [],
    this.categories = const [],
    this.failure,
    this.categoriesError,
    this.isAiSearch = false,
    this.aiQuery,
    this.unsupportedFilters = const [],
    this.clarificationMessage,
  });

  SearchState copyWith({
    SearchStatus? status,
    SearchLoadingPhase? loadingPhase,
    SearchFilter? filter,
    List<EstateEntity>? estates,
    List<CategoryEntity>? categories,
    Failure? failure,
    String? categoriesError,
    bool? isAiSearch,
    String? aiQuery,
    List<String>? unsupportedFilters,
    String? clarificationMessage,
    bool clearFailure = false,
    bool clearCategoriesError = false,
    bool clearAiQuery = false,
    bool clearClarificationMessage = false,
  }) {
    return SearchState(
      status: status ?? this.status,
      loadingPhase: loadingPhase ?? this.loadingPhase,
      filter: filter ?? this.filter,
      estates: estates ?? this.estates,
      categories: categories ?? this.categories,
      failure: clearFailure ? null : failure ?? this.failure,
      categoriesError: clearCategoriesError
          ? null
          : categoriesError ?? this.categoriesError,
      isAiSearch: isAiSearch ?? this.isAiSearch,
      aiQuery: clearAiQuery ? null : aiQuery ?? this.aiQuery,
      unsupportedFilters: unsupportedFilters ?? this.unsupportedFilters,
      clarificationMessage: clearClarificationMessage
          ? null
          : clarificationMessage ?? this.clarificationMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    loadingPhase,
    filter,
    estates,
    categories,
    failure,
    categoriesError,
    isAiSearch,
    aiQuery,
    unsupportedFilters,
    clarificationMessage,
  ];
}
