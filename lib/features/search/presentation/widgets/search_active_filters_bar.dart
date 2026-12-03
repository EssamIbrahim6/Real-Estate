import 'package:flutter/material.dart';

import '../../../../l10n/generated/app_localizations.dart';
import '../../../category/domain/entities/category_entity.dart';
import '../../../category/presentation/utils/category_icon_helper.dart';
import '../../domain/entities/search_filter.dart';

class SearchActiveFiltersBar extends StatelessWidget {
  const SearchActiveFiltersBar({
    required this.filter,
    required this.categories,
    required this.isAiSearch,
    required this.unsupportedFilters,
    required this.clarificationMessage,
    required this.onFilterUpdated,
    required this.onClearAll,
    super.key,
  });

  final SearchFilter filter;
  final List<CategoryEntity> categories;
  final bool isAiSearch;
  final List<String> unsupportedFilters;
  final String? clarificationMessage;
  final ValueChanged<SearchFilter> onFilterUpdated;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final chips = _buildFilterChips(context);
    final hasUnsupported = unsupportedFilters.isNotEmpty;
    final hasClarification =
        clarificationMessage != null && clarificationMessage!.trim().isNotEmpty;

    if (chips.isEmpty && !hasUnsupported && !hasClarification) {
      return const SizedBox.shrink();
    }

    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (chips.isNotEmpty) ...[
            Row(
              children: [
                if (isAiSearch) ...[
                  Icon(
                    Icons.auto_awesome_rounded,
                    size: 15,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    l10n?.searchActiveFilters ?? 'Active filters',
                    style: textTheme.labelMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: onClearAll,
                  child: Text(l10n?.searchClearAll ?? 'Clear all'),
                ),
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: chips.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) => chips[index],
              ),
            ),
          ],
          if (hasUnsupported) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.secondaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colors.outlineVariant.withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 17,
                    color: colors.onSecondaryContainer,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${l10n?.searchUnsupportedNote ?? 'Could not filter automatically:'} ${unsupportedFilters.join(', ')}',
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (hasClarification) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: colors.primaryContainer.withValues(alpha: 0.35),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.help_outline_rounded,
                    size: 17,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      clarificationMessage!,
                      style: textTheme.bodySmall?.copyWith(
                        color: colors.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildFilterChips(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chips = <Widget>[];

    if (filter.categoryId != null && filter.categoryId!.trim().isNotEmpty) {
      final categoryLabel = _resolveCategoryLabel(context, filter.categoryId!);
      chips.add(
        _chip(
          context,
          label: categoryLabel,
          onDeleted: () =>
              onFilterUpdated(filter.copyWith(clearCategoryId: true)),
        ),
      );
    }

    if (filter.listingType != null && filter.listingType!.trim().isNotEmpty) {
      final listingLabel = filter.listingType == 'rent'
          ? (l10n?.searchForRent ?? 'For Rent')
          : (l10n?.searchForSale ?? 'For Sale');
      chips.add(
        _chip(
          context,
          label: listingLabel,
          onDeleted: () =>
              onFilterUpdated(filter.copyWith(clearListingType: true)),
        ),
      );
    }

    if (filter.district != null && filter.district!.trim().isNotEmpty) {
      chips.add(
        _chip(
          context,
          label: filter.district!,
          onDeleted: () =>
              onFilterUpdated(filter.copyWith(clearDistrict: true)),
        ),
      );
    }

    if (filter.city != null && filter.city!.trim().isNotEmpty) {
      chips.add(
        _chip(
          context,
          label: filter.city!,
          onDeleted: () => onFilterUpdated(
            filter.copyWith(
              clearCity: true,
              locationTerms: filter.district != null
                  ? [filter.district!]
                  : const [],
            ),
          ),
        ),
      );
    }

    if (filter.minPrice != null || filter.maxPrice != null) {
      final priceLabel = _formatPriceRange(filter.minPrice, filter.maxPrice);
      chips.add(
        _chip(
          context,
          label: priceLabel,
          onDeleted: () => onFilterUpdated(
            filter.copyWith(clearMinPrice: true, clearMaxPrice: true),
          ),
        ),
      );
    }

    if (filter.bedrooms != null) {
      chips.add(
        _chip(
          context,
          label: l10n?.detailsBedrooms(filter.bedrooms!) ?? '${filter.bedrooms} Beds',
          onDeleted: () =>
              onFilterUpdated(filter.copyWith(clearBedrooms: true)),
        ),
      );
    }

    if (filter.bathrooms != null) {
      chips.add(
        _chip(
          context,
          label: l10n?.detailsBathrooms(filter.bathrooms!) ?? '${filter.bathrooms} Baths',
          onDeleted: () =>
              onFilterUpdated(filter.copyWith(clearBathrooms: true)),
        ),
      );
    }

    if (filter.isFurnished != null) {
      chips.add(
        _chip(
          context,
          label: filter.isFurnished!
              ? (l10n?.detailsFurnished ?? 'Furnished')
              : (l10n?.detailsUnfurnished ?? 'Unfurnished'),
          onDeleted: () =>
              onFilterUpdated(filter.copyWith(clearIsFurnished: true)),
        ),
      );
    }

    if (filter.minArea != null || filter.maxArea != null) {
      final minA = filter.minArea?.round();
      final maxA = filter.maxArea?.round();
      final label = minA != null && maxA != null
          ? '$minA–$maxA sqm'
          : minA != null
          ? '≥ $minA sqm'
          : '≤ $maxA sqm';
      chips.add(
        _chip(
          context,
          label: label,
          onDeleted: () => onFilterUpdated(
            filter.copyWith(clearMinArea: true, clearMaxArea: true),
          ),
        ),
      );
    }

    for (final amenity in filter.amenities) {
      chips.add(
        _chip(
          context,
          label: amenity,
          onDeleted: () {
            final updatedAmenities = filter.amenities
                .where((a) => a != amenity)
                .toList();
            onFilterUpdated(filter.copyWith(amenities: updatedAmenities));
          },
        ),
      );
    }

    if (isAiSearch && (filter.query?.trim().isNotEmpty ?? false)) {
      chips.add(
        _chip(
          context,
          label: filter.query!.trim(),
          onDeleted: () => onFilterUpdated(filter.copyWith(clearQuery: true)),
        ),
      );
    }

    return chips;
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required VoidCallback onDeleted,
  }) {
    final colors = Theme.of(context).colorScheme;
    return InputChip(
      label: Text(
        label,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
      visualDensity: VisualDensity.compact,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      backgroundColor: colors.surfaceContainerHighest.withValues(alpha: 0.65),
      side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.6)),
      deleteIcon: const Icon(Icons.close_rounded, size: 15),
      onDeleted: onDeleted,
    );
  }

  String _resolveCategoryLabel(BuildContext context, String categoryId) {
    for (final cat in categories) {
      if (cat.id == categoryId) {
        return CategoryIconHelper.getLocalizedName(context, cat.id, cat.name);
      }
    }
    return CategoryIconHelper.getLocalizedName(context, categoryId, categoryId);
  }

  String _formatPriceRange(double? minPrice, double? maxPrice) {
    String fmt(double v) {
      if (v >= 1000000) {
        final m = v / 1000000;
        return '${m == m.roundToDouble() ? m.toInt() : m.toStringAsFixed(1)}M';
      }
      if (v >= 1000) {
        final k = v / 1000;
        return '${k == k.roundToDouble() ? k.toInt() : k.toStringAsFixed(1)}K';
      }
      return v.toInt().toString();
    }

    if (minPrice != null && maxPrice != null) {
      return '${fmt(minPrice)} – ${fmt(maxPrice)} EGP';
    }
    if (minPrice != null) {
      return '≥ ${fmt(minPrice)} EGP';
    }
    return '≤ ${fmt(maxPrice!)} EGP';
  }
}
