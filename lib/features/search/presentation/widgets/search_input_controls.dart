import 'package:flutter/material.dart';

import '../../../../core/constants/app_dimensions.dart';

class SearchInputControls extends StatelessWidget {
  const SearchInputControls({
    required this.controller,
    required this.hintText,
    required this.aiHintText,
    required this.voiceTooltip,
    required this.clearTooltip,
    required this.searchTooltip,
    required this.filterTooltip,
    required this.aiTooltip,
    required this.isAiMode,
    required this.onAiModePressed,
    required this.speechAvailable,
    required this.isListening,
    required this.onSubmitted,
    required this.onVoicePressed,
    required this.onClearPressed,
    required this.onSearchPressed,
    required this.onFiltersPressed,
    super.key,
  });

  final TextEditingController controller;
  final String hintText;
  final String aiHintText;
  final String voiceTooltip;
  final String clearTooltip;
  final String searchTooltip;
  final String filterTooltip;
  final String aiTooltip;
  final bool isAiMode;
  final bool speechAvailable;
  final bool isListening;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onVoicePressed;
  final VoidCallback onClearPressed;
  final VoidCallback onSearchPressed;
  final VoidCallback onFiltersPressed;
  final VoidCallback onAiModePressed;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: onSubmitted,
            decoration: InputDecoration(
              hintText: isAiMode ? aiHintText : hintText,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (speechAvailable)
                    IconButton(
                      tooltip: voiceTooltip,
                      onPressed: onVoicePressed,
                      icon: Icon(
                        isListening
                            ? Icons.mic_rounded
                            : Icons.mic_none_rounded,
                        color: isListening
                            ? colors.primary
                            : colors.onSurfaceVariant,
                      ),
                    ),
                  if (controller.text.isNotEmpty)
                    IconButton(
                      tooltip: clearTooltip,
                      onPressed: onClearPressed,
                      icon: const Icon(Icons.close_rounded),
                    ),
                  IconButton(
                    tooltip: searchTooltip,
                    onPressed: onSearchPressed,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ],
              ),
              filled: true,
              fillColor: colors.surfaceContainerLow,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.p16,
                vertical: AppDimensions.p16,
              ),
              border: OutlineInputBorder(
                borderRadius: AppDimensions.radius12,
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppDimensions.radius12,
                borderSide: BorderSide(color: colors.outlineVariant),
              ),
            ),
          ),
        ),
        const SizedBox(width: 9),
        IconButton.filledTonal(
          tooltip: filterTooltip,
          onPressed: onFiltersPressed,
          icon: const Icon(Icons.tune_rounded),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: aiTooltip,
          onPressed: onAiModePressed,
          icon: Icon(
            Icons.auto_awesome_outlined,
            size: 20,
            color: isAiMode ? colors.primary : colors.onSurfaceVariant,
          ),
          style: IconButton.styleFrom(
            backgroundColor: isAiMode
                ? colors.primary.withValues(alpha: 0.10)
                : Colors.transparent,
            minimumSize: Size.square(36),
          ),
        ),
      ],
    );
  }
}
