import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:vcollect/features/settings/preferences_scope.dart';

import '../../helpers/fake_preferences.dart';
import '../../helpers/pump_app.dart';

void main() {
  testWidgets('screens can reach the preferences given to the app', (
    tester,
  ) async {
    final prefs = fakePreferences({'greeting': 'hello, world'});
    await pumpVCollectApp(tester, preferences: prefs);

    final context = tester.element(find.byType(Scaffold).first);
    expect(PreferencesScope.of(context), same(prefs));
  });

  test(
    'fakePreferences starts from the given values and stores writes',
    () async {
      final prefs = fakePreferences({'count': 3});
      expect(await prefs.getInt('count'), 3);

      await prefs.setBool('flag', true);
      expect(await prefs.getBool('flag'), true);
    },
  );
}
