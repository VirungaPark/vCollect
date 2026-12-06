import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vcollect/features/map/widgets/zoom_buttons.dart';
import 'package:vcollect/strings.dart';
import 'package:vcollect/theme/app_colors.dart';
import 'package:vcollect/theme/app_theme.dart';

Future<({List<String> taps})> _pumpButtons(
  WidgetTester tester, {
  bool canZoomIn = true,
  bool canZoomOut = true,
}) async {
  final taps = <String>[];
  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(
        body: Center(
          child: ZoomButtons(
            canZoomIn: canZoomIn,
            canZoomOut: canZoomOut,
            onZoomIn: () => taps.add('in'),
            onZoomOut: () => taps.add('out'),
          ),
        ),
      ),
    ),
  );
  return (taps: taps);
}

Color? _iconColor(WidgetTester tester, IconData icon) =>
    tester.widget<Icon>(find.byIcon(icon)).color;

String _hint(WidgetTester tester, String tooltip) =>
    tester.getSemantics(find.byTooltip(tooltip)).hint;

void main() {
  testWidgets('both buttons look normal away from the limits', (tester) async {
    await _pumpButtons(tester);

    expect(_iconColor(tester, Icons.add), AppColors.ink);
    expect(_iconColor(tester, Icons.remove), AppColors.ink);
    expect(_hint(tester, AppStrings.zoomIn), isEmpty);
    expect(_hint(tester, AppStrings.zoomOut), isEmpty);
  });

  testWidgets('+ dims and explains itself at the closest zoom', (tester) async {
    await _pumpButtons(tester, canZoomIn: false);

    expect(_iconColor(tester, Icons.add), ZoomButtons.limitIconColor);
    expect(_iconColor(tester, Icons.remove), AppColors.ink);
    expect(_hint(tester, AppStrings.zoomIn), AppStrings.zoomInLimit);
    expect(_hint(tester, AppStrings.zoomOut), isEmpty);
  });

  testWidgets('− dims and explains itself at the farthest zoom', (
    tester,
  ) async {
    await _pumpButtons(tester, canZoomOut: false);

    expect(_iconColor(tester, Icons.remove), ZoomButtons.limitIconColor);
    expect(_iconColor(tester, Icons.add), AppColors.ink);
    expect(_hint(tester, AppStrings.zoomOut), AppStrings.zoomOutLimit);
    expect(_hint(tester, AppStrings.zoomIn), isEmpty);
  });

  testWidgets('dimmed buttons still respond to a tap', (tester) async {
    final (:taps) = await _pumpButtons(
      tester,
      canZoomIn: false,
      canZoomOut: false,
    );

    await tester.tap(find.byTooltip(AppStrings.zoomIn));
    await tester.tap(find.byTooltip(AppStrings.zoomOut));

    expect(taps, ['in', 'out']);
  });
}
