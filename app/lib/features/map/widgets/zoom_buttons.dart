import 'package:flutter/material.dart';

import '../../../strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';

/// Round + and − buttons, so zooming never needs a two-finger pinch
/// (NFR-6).
class ZoomButtons extends StatelessWidget {
  const ZoomButtons({
    super.key,
    required this.onZoomIn,
    required this.onZoomOut,
    this.canZoomIn = true,
    this.canZoomOut = true,
  });

  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;

  /// False at the closest zoom, which dims +.
  final bool canZoomIn;

  /// False at the farthest zoom, which dims −.
  final bool canZoomOut;

  /// Icon color of a button at its limit. Faded ink rather than a new
  /// color, so it reads as "not now" without suggesting an error.
  static final limitIconColor = AppColors.ink.withValues(alpha: 0.38);

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _RoundMapButton(
          icon: Icons.add,
          tooltip: AppStrings.zoomIn,
          limitHint: canZoomIn ? null : AppStrings.zoomInLimit,
          onPressed: onZoomIn,
        ),
        const SizedBox(height: AppSpacing.s8),
        _RoundMapButton(
          icon: Icons.remove,
          tooltip: AppStrings.zoomOut,
          limitHint: canZoomOut ? null : AppStrings.zoomOutLimit,
          onPressed: onZoomOut,
        ),
      ],
    );
  }
}

class _RoundMapButton extends StatelessWidget {
  const _RoundMapButton({
    required this.icon,
    required this.tooltip,
    required this.limitHint,
    required this.onPressed,
  });

  final IconData icon;
  final String tooltip;

  /// Why the button can't act right now, or null when it can.
  final String? limitHint;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final atLimit = limitHint != null;
    
    return MergeSemantics(
      child: Semantics(
        // Screen readers can't see the fade, so they hear the reason.
        hint: limitHint,
        child: Material(
          color: atLimit ? AppColors.page : AppColors.card,
          shape: const CircleBorder(),
          elevation: atLimit ? 1 : 3,
          shadowColor: AppColors.ink,
          child: IconButton(
            icon: Icon(
              icon,
              color: atLimit ? ZoomButtons.limitIconColor : AppColors.ink,
            ),
            tooltip: tooltip,
            iconSize: 26,
            constraints: const BoxConstraints.tightFor(width: 52, height: 52),
            onPressed: onPressed,
          ),
        ),
      ),
    );
  }
}
