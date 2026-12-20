import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PreferencesScope extends InheritedWidget {
  const PreferencesScope({
    super.key,
    required this.preferences,
    required super.child,
  });
  final SharedPreferencesAsync preferences;

  static SharedPreferencesAsync of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<PreferencesScope>();
    assert(scope != null, 'No PreferencesScope found in context');
    return scope!.preferences;
  }

  @override
  bool updateShouldNotify(PreferencesScope oldWidget) =>
      preferences != oldWidget.preferences;
}
