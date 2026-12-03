import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../strings.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_theme.dart';

/// The agent's own position: a lake blue dot with a "You are here" pill
/// under it.
///
/// The dot sits in the exact center of [size], so the map marker can be
/// centered on the position.
class PositionMarker extends StatelessWidget {
  const PositionMarker({super.key, this.showLabel = true});

  static const size = Size(180, 120);

  /// False leaves out the pill, for when it would cover a field label.
  final bool showLabel;

  /// Where the pill sits for a dot at [dot], given the pill's size.
  static Rect labelRect(Offset dot, Size pill) => Rect.fromLTWH(
    dot.dx - pill.width / 2,
    dot.dy + size.height / 2 - pill.height,
    pill.width,
    pill.height,
  );

  @override
  Widget build(BuildContext context) {
    return SizedBox.fromSize(
      size: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.lakeBlue.withValues(alpha: 0.25),
            ),
          ),
          // The thin ink edge keeps the dot at 3:1 on pale map tiles, where
          // lake blue alone falls short. Without the pill, the dot carries
          // its words itself so screen readers still hear where the agent
          // is.
          Semantics(
            label: showLabel ? null : AppStrings.youAreHere,
            child: Container(
              width: 27,
              height: 27,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.lakeBlue,
                border: Border.all(color: AppColors.white, width: 3),
              ),
              foregroundDecoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.ink,
                  width: 1.5,
                  strokeAlign: BorderSide.strokeAlignOutside,
                ),
              ),
            ),
          ),
          if (showLabel)
            const Align(
              alignment: Alignment.bottomCenter,
              child: MapLabelPill(text: AppStrings.youAreHere),
            ),
        ],
      ),
    );
  }
}

/// A white label pill on the map, shared by field names and the position
/// marker.
class MapLabelPill extends StatelessWidget {
  const MapLabelPill({super.key, required this.text});

  final String text;

  static const _padding = EdgeInsets.symmetric(
    horizontal: AppSpacing.s8,
    vertical: AppSpacing.s4,
  );
  static const _textStyle = TextStyle(
    color: AppColors.ink,
    fontSize: 13,
    fontWeight: FontWeight.w700,
  );

  /// The size a pill for [text] takes on screen inside a marker of [box],
  /// so the map can tell where labels would collide before drawing them.
  static Size sizeFor(BuildContext context, String text, {required Size box}) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: DefaultTextStyle.of(context).style.merge(_textStyle),
      ),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final natural = Size(
      painter.width + _padding.horizontal,
      painter.height + _padding.vertical,
    );
    painter.dispose();
    // Matches the FittedBox below, which shrinks a pill too big for its box.
    final scale = math.min(
      1.0,
      math.min(box.width / natural.width, box.height / natural.height),
    );
    return natural * scale;
  }

  @override
  Widget build(BuildContext context) {
    // Labels must fit their marker box, so very large text scales down
    // instead of overflowing onto the map.
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: _padding,
        decoration: ShapeDecoration(
          color: AppColors.card,
          shape: const StadiumBorder(),
          shadows: [
            BoxShadow(
              color: AppColors.ink.withValues(alpha: 0.2),
              blurRadius: 4,
              offset: const Offset(0, 1),
            ),
          ],
        ),
        child: Text(text, style: _textStyle),
      ),
    );
  }
}
