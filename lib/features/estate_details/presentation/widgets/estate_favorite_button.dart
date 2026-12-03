import 'package:flutter/material.dart';

class EstateFavoriteButton extends StatelessWidget {
  final bool isFavorite;
  final bool isLoading;
  final VoidCallback? onPressed;

  const EstateFavoriteButton({
    super.key,
    required this.isFavorite,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return CircleAvatar(
      backgroundColor: colors.surface,
      radius: 20,
      child: IconButton(
        key: const Key('estate-favorite-button'),
        icon: isLoading
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colors.primary,
                ),
              )
            : Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                color: isFavorite ? colors.error : colors.onSurface,
                size: 20,
              ),
        tooltip: 'Toggle favorite',
        onPressed: isLoading ? null : onPressed,
      ),
    );
  }
}
