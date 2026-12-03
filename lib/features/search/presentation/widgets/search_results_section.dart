import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_error_view.dart';
import '../../../../core/widgets/app_skeleton.dart';
import '../../../estate/domain/entities/estate_entity.dart';
import '../../../home/presentation/widgets/estate_card.dart';
import '../cubit/search_state.dart';

class SearchResultsSection extends StatelessWidget {
  const SearchResultsSection({
    required this.status,
    required this.estates,
    required this.initialTitle,
    required this.initialHint,
    required this.emptyTitle,
    required this.emptyHint,
    required this.errorMessage,
    required this.onRetry,
    required this.onEstateTap,
    this.loadingMessage,
    this.examplesTitle,
    this.exampleQueries = const [],
    this.onExampleTap,
    this.showRetry = true,
    super.key,
  });

  final SearchStatus status;
  final List<EstateEntity> estates;
  final String initialTitle;
  final String initialHint;
  final String emptyTitle;
  final String emptyHint;
  final String errorMessage;
  final VoidCallback onRetry;
  final ValueChanged<EstateEntity> onEstateTap;
  final String? loadingMessage;
  final String? examplesTitle;
  final List<String> exampleQueries;
  final ValueChanged<String>? onExampleTap;
  final bool showRetry;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case SearchStatus.initial:
        if (exampleQueries.isEmpty || onExampleTap == null) {
          return AppEmptyState(
            icon: Icons.search_rounded,
            title: initialTitle,
            description: initialHint,
          );
        }
        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.p20,
            vertical: 12,
          ),
          child: Column(
            children: [
              AppEmptyState(
                icon: Icons.search_rounded,
                title: initialTitle,
                description: initialHint,
              ),
              const SizedBox(height: 8),
              if (examplesTitle != null)
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    examplesTitle!,
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: exampleQueries
                    .map(
                      (example) => ActionChip(
                        avatar: Icon(
                          Icons.auto_awesome_rounded,
                          size: 15,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                        label: Text(
                          example,
                          style: const TextStyle(fontSize: 12),
                        ),
                        onPressed: () => onExampleTap!(example),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        );
      case SearchStatus.loading:
        return Column(
          children: [
            if (loadingMessage != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimensions.p20,
                  4,
                  AppDimensions.p20,
                  8,
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        loadingMessage!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: Theme.of(context).colorScheme.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: estates.isEmpty
                  ? const EstateListSkeleton(itemCount: 4)
                  : Stack(
                      children: [
                        SearchResultsList(
                          estates: estates,
                          onEstateTap: onEstateTap,
                        ),
                        const Align(
                          alignment: Alignment.topCenter,
                          child: LinearProgressIndicator(),
                        ),
                      ],
                    ),
            ),
          ],
        );
      case SearchStatus.failure:
        return AppErrorView(
          message: errorMessage,
          onRetry: showRetry ? onRetry : null,
        );
      case SearchStatus.empty:
        return AppEmptyState(
          icon: Icons.search_off_rounded,
          title: emptyTitle,
          description: emptyHint,
        );
      case SearchStatus.success:
        return SearchResultsList(estates: estates, onEstateTap: onEstateTap);
    }
  }
}

class SearchResultsList extends StatelessWidget {
  const SearchResultsList({
    required this.estates,
    required this.onEstateTap,
    super.key,
  });

  final List<EstateEntity> estates;
  final ValueChanged<EstateEntity> onEstateTap;

  @override
  Widget build(BuildContext context) => ListView.separated(
    padding: const EdgeInsets.all(AppDimensions.p20),
    itemCount: estates.length,
    separatorBuilder: (_, _) => const SizedBox(height: 16),
    itemBuilder: (context, index) {
      final estate = estates[index];
      return EstateCard(
        estate: estate,
        width: double.infinity,
        onTap: () => onEstateTap(estate),
      );
    },
  );
}
