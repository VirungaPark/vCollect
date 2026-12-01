import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vcollect/features/home/home_screen.dart';
import 'package:vcollect/strings.dart';

import 'helpers/accessibility.dart';
import 'helpers/pump_app.dart';

Finder _homeText(String label) =>
    find.descendant(of: find.byType(HomeScreen), matching: find.text(label));

Future<void> _scrollToAndTap(WidgetTester tester, String label) async {
  final target = _homeText(label);
  await tester.scrollUntilVisible(
    target,
    200,
    scrollable: find.descendant(
      of: find.byType(HomeScreen),
      matching: find.byType(Scrollable),
    ),
  );
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

void main() {
  group('HomeScreen content', () {
    testWidgets('shows agent, campaign, offline status, and pending count', (
      tester,
    ) async {
      await pumpScreen(tester, const HomeScreen());

      expect(find.text(AppStrings.placeholderAgentName), findsOneWidget);
      expect(find.text(AppStrings.placeholderCampaignName), findsOneWidget);
      expect(find.text(AppStrings.statusOffline), findsOneWidget);
      expect(find.text(AppStrings.filesWaitingToSend(3)), findsOneWidget);
    });

    testWidgets('shows online status, zero pending files, and empty state', (
      tester,
    ) async {
      await pumpScreen(
        tester,
        const HomeScreen(
          status: HomeStatus(
            agentName: AppStrings.placeholderAgentName,
            campaignName: AppStrings.placeholderCampaignName,
            isOnline: true,
            pendingCount: 0,
          ),
        ),
      );

      expect(find.text(AppStrings.statusOnline), findsOneWidget);
      expect(find.text(AppStrings.filesWaitingToSend(0)), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text(AppStrings.homePendingEmpty),
        200,
      );
      expect(find.text(AppStrings.homePendingEmpty), findsOneWidget);
    });

    testWidgets('shows singular label for one pending file', (tester) async {
      await pumpScreen(
        tester,
        const HomeScreen(
          status: HomeStatus(
            agentName: AppStrings.placeholderAgentName,
            campaignName: AppStrings.placeholderCampaignName,
            isOnline: false,
            pendingCount: 1,
          ),
        ),
      );

      expect(find.text(AppStrings.filesWaitingToSend(1)), findsOneWidget);
    });

    testWidgets('renders every main action button', (tester) async {
      await pumpVCollectApp(tester);

      for (final label in [
        AppStrings.newFarmer,
        AppStrings.homeFindFarmerAction,
        AppStrings.fieldWalkTitle,
        AppStrings.mapTitle,
        AppStrings.sendToOfficeTitle,
        AppStrings.settingsTitle,
      ]) {
        await tester.scrollUntilVisible(
          _homeText(label),
          200,
          scrollable: find.descendant(
            of: find.byType(HomeScreen),
            matching: find.byType(Scrollable),
          ),
        );
        expect(_homeText(label), findsOneWidget, reason: label);
      }
    });

    testWidgets('renders cleanly at 200% text scale on a phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      await pumpVCollectApp(tester);

      expect(tester.takeException(), isNull);
      expect(_homeText(AppStrings.newFarmer), findsOneWidget);
    });
  });

  group('HomeScreen interactions', () {
    testWidgets('tapping Offline status shows a plain-language message', (
      tester,
    ) async {
      await pumpVCollectApp(tester);

      await tester.tap(_homeText(AppStrings.statusOffline));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.statusOfflineMessage), findsOneWidget);
    });

    testWidgets('tapping pending files chip opens Send to office', (
      tester,
    ) async {
      await pumpVCollectApp(tester);

      await tester.tap(_homeText(AppStrings.filesWaitingToSend(3)));
      await tester.pumpAndSettle();

      expect(find.text(AppStrings.sendToOfficeDescription), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });

    testWidgets('tapping an unfinished work row opens its destination', (
      tester,
    ) async {
      await pumpVCollectApp(tester);

      await _scrollToAndTap(tester, AppStrings.placeholderPendingFarmerOne);

      expect(find.text(AppStrings.fieldWalkDescription), findsOneWidget);
      expect(find.byType(NavigationBar), findsNothing);
    });
  });

  group('HomeScreen navigation', () {
    const routes = {
      AppStrings.newFarmer: AppStrings.findFarmerDescription,
      AppStrings.homeFindFarmerAction: AppStrings.searchDescription,
      AppStrings.fieldWalkTitle: AppStrings.fieldWalkDescription,
      AppStrings.mapTitle: AppStrings.mapDescription,
      AppStrings.sendToOfficeTitle: AppStrings.sendToOfficeDescription,
      AppStrings.settingsTitle: AppStrings.settingsDescription,
    };

    for (final MapEntry(key: label, value: destination) in routes.entries) {
      testWidgets('$label pushes its route and back returns Home', (
        tester,
      ) async {
        await pumpVCollectApp(tester);

        await _scrollToAndTap(tester, label);

        expect(find.text(destination), findsOneWidget);
        expect(find.byType(NavigationBar), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(HomeScreen), findsOneWidget);
        expect(find.byType(NavigationBar), findsOneWidget);
      });
    }
  });

  testWidgets('HomeScreen meets tap-target guidelines', (tester) async {
    await pumpScreen(tester, const HomeScreen());

    await expectMeetsTapTargetGuidelines(tester);
  });
}
