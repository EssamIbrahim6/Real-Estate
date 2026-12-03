import 'package:flutter/material.dart';

import '../../../../core/helpers/spacing.dart';

class SetupStepHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const SetupStepHeader({
    super.key,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.w800,
            color: colors.onSurface,
            letterSpacing: -0.5,
            height: 1.25,
          ),
        ),
        verticalSpace(8),
        Text(
          subtitle,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: colors.onSurfaceVariant,
            height: 1.45,
          ),
        ),
      ],
    );
  }
}
