import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/errors/failures.dart';
import '../../../../core/router/route_names.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../map/domain/models/map_screen_args.dart';
import '../../domain/entities/search_filter.dart';
import '../cubit/search_cubit.dart';
import '../cubit/search_state.dart';
import '../widgets/search_active_filters_bar.dart';
import '../widgets/search_filter_sheet.dart';
import '../widgets/search_input_controls.dart';
import '../widgets/search_results_section.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.initialPrompt = '',
    this.startInAiMode = false,
  });

  final String initialPrompt;
  final bool startInAiMode;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _queryController = TextEditingController();
  final SpeechToText _speech = SpeechToText();
  bool _isListening = false;
  bool _speechAvailable = false;
  late bool _isAiMode;

  /// Debounce timer for live search — fires ~350 ms after the user stops typing.
  Timer? _debounceTimer;

  /// How long to wait after the last keystroke before issuing a search.
  static const _debounceDuration = Duration(milliseconds: 350);
  bool _suppressQuerySearch = false;

  @override
  void initState() {
    super.initState();
    _isAiMode = widget.startInAiMode;
    _queryController.text = widget.initialPrompt;
    final cubit = context.read<SearchCubit>();
    cubit.loadCategories();
    // Wire live search: every keystroke resets the debounce timer.
    _queryController.addListener(_onQueryChanged);
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      _speechAvailable = await _speech.initialize();
      if (mounted) setState(() {});
    } catch (_) {
      _speechAvailable = false;
      if (mounted) setState(() {});
    }
  }

  @override
  void dispose() {
    _debounceTimer?.cancel();
    _speech.stop();
    _queryController
      ..removeListener(_onQueryChanged)
      ..dispose();
    super.dispose();
  }

  void _onQueryChanged() {
    // Rebuild to show/hide the clear button immediately.
    setState(() {});
    if (_suppressQuerySearch || _isAiMode) return;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(_debounceDuration, _runSearch);
  }

  Future<void> _runSearch() async {
    _debounceTimer?.cancel();
    if (!mounted) return;
    final rawQuery = _queryController.text.trim();
    if (_isAiMode) {
      if (rawQuery.isNotEmpty) {
        await context.read<SearchCubit>().smartSearch(rawQuery);
      }
      return;
    }
    final cubit = context.read<SearchCubit>();
    final current = cubit.state.filter;
    await cubit.search(
      current.copyWith(
        query: rawQuery.isEmpty ? null : rawQuery,
        clearQuery: rawQuery.isEmpty,
      ),
    );
  }

  void _toggleAiMode() {
    _debounceTimer?.cancel();
    setState(() => _isAiMode = !_isAiMode);
  }

  Future<void> _toggleListening() async {
    if (!_speechAvailable) return;
    if (_isListening) {
      await _speech.stop();
      setState(() => _isListening = false);
      return;
    }
    setState(() => _isListening = true);
    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;
        _suppressQuerySearch = true;
        _queryController.text = result.recognizedWords;
        _suppressQuerySearch = false;
        if (result.finalResult) {
          _runSearch();
        }
      },
      listenOptions: SpeechListenOptions(
        localeId: Localizations.localeOf(context).languageCode == 'ar'
            ? 'ar'
            : 'en',
      ),
    );
  }

  Future<void> _openFilters(SearchState state) async {
    final currentFilter = state.filter;
    final filter = await showModalBottomSheet<SearchFilter>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      builder: (_) => SearchFilterSheet(
        initialFilter: currentFilter.copyWith(
          query: state.isAiSearch
              ? currentFilter.query
              : (_queryController.text.trim().isEmpty
                    ? null
                    : _queryController.text.trim()),
          clearQuery: !state.isAiSearch && _queryController.text.trim().isEmpty,
        ),
        categories: state.categories,
      ),
    );
    if (!mounted || filter == null) return;
    // Cancel any pending debounce — the filter sheet already sets a full filter.
    _debounceTimer?.cancel();
    if (!state.isAiSearch) {
      _suppressQuerySearch = true;
      _queryController.text = filter.query ?? '';
      _suppressQuerySearch = false;
    }
    await context.read<SearchCubit>().updateFilter(filter);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SafeArea(
      child: Scaffold(
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        appBar: AppBar(
          title: Text(l10n?.searchTitle ?? 'Search properties'),
          actions: [
            BlocBuilder<SearchCubit, SearchState>(
              builder: (context, state) => IconButton(
                tooltip: l10n?.searchViewOnMap ?? 'View on map',
                icon: const Icon(Icons.map_outlined),
                onPressed: () {
                  context.push(
                    AppRoutes.map,
                    extra: MapScreenArgs(
                      estates: state.estates,
                      title: l10n?.mapSearchTitle ?? 'Search Map',
                    ),
                  );
                },
              ),
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.p20,
                AppDimensions.p12,
                AppDimensions.p20,
                AppDimensions.p8,
              ),
              child: BlocBuilder<SearchCubit, SearchState>(
                builder: (context, state) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SearchInputControls(
                        controller: _queryController,
                        hintText: l10n?.searchHint ?? 'Search estates…',
                        aiHintText:
                            l10n?.searchAiHint ??
                            'Describe the home you are looking for.',
                        voiceTooltip: l10n?.searchVoiceSearch ?? 'Voice search',
                        clearTooltip: l10n?.commonClear ?? 'Clear search',
                        searchTooltip: l10n?.commonSearch ?? 'Search',
                        filterTooltip: l10n?.searchFilters ?? 'Filters',
                        aiTooltip: l10n?.searchAiModeTooltip ?? 'AI search',
                        isAiMode: _isAiMode,
                        onAiModePressed: _toggleAiMode,
                        speechAvailable: _speechAvailable,
                        isListening: _isListening,
                        onSubmitted: (_) => _runSearch(),
                        onVoicePressed: _toggleListening,
                        onClearPressed: () {
                          _suppressQuerySearch = true;
                          _queryController.clear();
                          _suppressQuerySearch = false;
                          _debounceTimer?.cancel();
                          context.read<SearchCubit>().reset();
                        },
                        onSearchPressed: _runSearch,
                        onFiltersPressed: () => _openFilters(state),
                      ),
                      if (_isAiMode &&
                          state.status == SearchStatus.initial &&
                          _queryController.text.trim().isEmpty) ...[
                        const SizedBox(height: AppDimensions.p8),
                        CompactAiExamples(
                          onExampleTap: (example) {
                            _suppressQuerySearch = true;
                            _queryController.text = example;
                            _suppressQuerySearch = false;
                            _runSearch();
                          },
                        ),
                      ],
                    ],
                  );
                },
              ),
            ),
            BlocBuilder<SearchCubit, SearchState>(
              builder: (context, state) => SearchActiveFiltersBar(
                filter: state.filter,
                categories: state.categories,
                isAiSearch: state.isAiSearch,
                unsupportedFilters: state.unsupportedFilters,
                clarificationMessage: state.clarificationMessage,
                onFilterUpdated: (updated) {
                  if (!state.isAiSearch && updated.query == null) {
                    _suppressQuerySearch = true;
                    _queryController.clear();
                    _suppressQuerySearch = false;
                  }
                  context.read<SearchCubit>().updateFilter(updated);
                },
                onClearAll: () {
                  _suppressQuerySearch = true;
                  _queryController.clear();
                  _suppressQuerySearch = false;
                  _debounceTimer?.cancel();
                  context.read<SearchCubit>().reset();
                },
              ),
            ),
            Expanded(
              child: BlocBuilder<SearchCubit, SearchState>(
                builder: (context, state) {
                  return SearchResultsSection(
                    status: state.status,
                    estates: state.estates,
                    loadingMessage: _loadingMessage(state, l10n),
                    initialTitle:
                        l10n?.searchInitialTitle ?? 'Find your next home',
                    initialHint: l10n?.searchInitialHint ??
                        'Search by keyword or use filters to explore available properties.',
                    emptyTitle: l10n?.searchNoResults ?? 'No estates found',
                    emptyHint:
                        state.clarificationMessage ??
                        l10n?.searchNoResultsHint ??
                        'Try changing your search or filters.',
                    errorMessage: _localizedFailure(l10n, state),
                    showRetry: !_isQuotaExhausted(state),
                    onRetry: () => context.read<SearchCubit>().retry(),
                    onEstateTap: (estate) => context.push(
                      '${AppRoutes.propertyDetails}/${estate.id}',
                      extra: estate,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _loadingMessage(SearchState state, AppLocalizations? l10n) {
    if (state.status != SearchStatus.loading || !state.isAiSearch) return null;
    return switch (state.loadingPhase) {
      SearchLoadingPhase.parsingAi =>
        l10n?.searchAiParsing ?? 'Understanding your request...',
      SearchLoadingPhase.searchingProperties =>
        l10n?.searchAiSearching ?? 'Searching matching properties...',
      SearchLoadingPhase.none => null,
    };
  }

  String _localizedFailure(AppLocalizations? l10n, SearchState state) {
    final failure = state.failure;
    if (!state.isAiSearch || failure == null) {
      return failure?.message ??
          l10n?.homeLoadError ??
          'Search could not be completed.';
    }
    if (failure is ServerFailure) {
      if (failure.statusCode == 401 || failure.statusCode == 403) {
        return l10n?.searchAiAuthError ??
            'AI search is not authorized. Manual search is still available.';
      }
      if (failure.statusCode == 429) {
        return failure.message.toLowerCase().contains('quota')
            ? l10n?.searchAiQuotaError ??
                'AI search has reached its current service quota. Manual search is still available.'
            : l10n?.searchAiRateLimitError ??
                  'AI search is temporarily busy. Please wait a moment before trying again.';
      }
      if (failure.statusCode != null && failure.statusCode! >= 500) {
        return l10n?.searchAiServiceError ??
            'AI search is temporarily unavailable. Manual search is still available.';
      }
    }
    if (failure is NetworkFailure) {
      return l10n?.searchAiServiceError ??
          'AI search is temporarily unavailable. Manual search is still available.';
    }
    return failure.message;
  }

  bool _isQuotaExhausted(SearchState state) =>
      state.isAiSearch &&
      state.failure is ServerFailure &&
      state.failure?.statusCode == 429 &&
      state.failure!.message.toLowerCase().contains('quota');
}

class CompactAiExamples extends StatelessWidget {
  const CompactAiExamples({super.key, required this.onExampleTap});

  final ValueChanged<String> onExampleTap;

  static const _englishExamples = [
    'Apartment in New Cairo under 2 million',
    'Villa for rent with a swimming pool',
  ];
  static const _arabicExamples = [
    'شقة في القاهرة الجديدة أقل من 2 مليون',
    'فيلا للإيجار مع حمام سباحة',
  ];

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final examples = isArabic ? _arabicExamples : _englishExamples;
    final colors = Theme.of(context).colorScheme;

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final example in examples)
          ActionChip(
            visualDensity: VisualDensity.compact,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            backgroundColor: colors.surfaceContainerHighest.withValues(alpha: 0.6),
            side: BorderSide.none,
            label: Text(
              example,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurfaceVariant,
              ),
            ),
            onPressed: () => onExampleTap(example),
          ),
      ],
    );
  }
}
