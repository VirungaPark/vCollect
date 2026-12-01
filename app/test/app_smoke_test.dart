import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vcollect/features/home/home_screen.dart';
import 'package:vcollect/strings.dart';
import 'package:vcollect/widgets/placeholder_body.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('the app builds and launches straight to Home', (tester) async {
    await pumpVCollectApp(tester);

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text(AppStrings.newFarmer), findsOneWidget);
  });

  testWidgets('PlaceholderBody shows its title and description', (
    tester,
  ) async {
    await pumpScreen(
      tester,
      const Scaffold(
        body: PlaceholderBody(title: 'A title', description: 'A description'),
      ),
    );

    expect(find.text('A title'), findsOneWidget);
    expect(find.text('A description'), findsOneWidget);
  });
}
