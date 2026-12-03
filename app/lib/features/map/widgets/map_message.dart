import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';

/// A short message shown over the bottom of the map.
///
/// The Map screen uses this instead of a snack bar: a snack bar rises from
/// the bottom of the screen and covered My position, the main action, for
/// several seconds after every message. Looks like the app's snack bar so
/// messages read the same everywhere.
class MapMessage extends StatelessWidget {
  const MapMessage({super.key, required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // A snack bar is announced by the system; this has to ask for it.
      container: true,
      liveRegion: true,
      child: Material(
        color: AppColors.ink,
        elevation: 4,
        shadowColor: AppColors.ink,
        borderRadius: BorderRadius.circular(AppRadii.card),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s12,
          ),
          child: Text(
            text,
            style: const TextStyle(color: AppColors.white, fontSize: 16),
          ),
        ),
      ),
    );
  }
}
