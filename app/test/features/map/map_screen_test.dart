import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vcollect/features/map/basemap_source.dart';
import 'package:vcollect/features/map/data/sample_field.dart';
import 'package:vcollect/features/map/map_geometry.dart';
import 'package:vcollect/features/map/map_screen.dart';
import 'package:vcollect/features/map/position_source.dart';
import 'package:vcollect/features/map/widgets/map_controls.dart';
import 'package:vcollect/features/map/widgets/map_message.dart';
import 'package:vcollect/features/map/widgets/zoom_buttons.dart';
import 'package:vcollect/strings.dart';
import 'package:vcollect/theme/app_colors.dart';

import '../../helpers/fake_map_services.dart';
import '../../helpers/navigation.dart';
import '../../helpers/pump_app.dart';

Future<FakePositionSource> _pumpMap(
  WidgetTester tester, {
  LocationAccess access = LocationAccess.granted,
  BasemapSource basemap = const NoBasemapSource(),
  FieldsSource fields = const FakeFieldsSource(),
}) async {
  final positions = FakePositionSource(access: access);
  await pumpScreen(
    tester,
    const MapScreen(),
    mapServices: fakeMapServices(
      positions: positions,
      basemap: basemap,
      fields: fields,
    ),
  );
  return positions;
}

MapController _controller(WidgetTester tester) =>
    tester.widget<FlutterMap>(find.byType(FlutterMap)).mapController!;

MapCamera _camera(WidgetTester tester) => _controller(tester).camera;

ZoomButtons _zoomButtons(WidgetTester tester) =>
    tester.widget<ZoomButtons>(find.byType(ZoomButtons));

/// Taps the zoom button with [tooltip] until the zoom stops changing, so
/// the test needn't know where the limit is. Stops before a tap at the
/// limit, which would show a message.
Future<void> _tapUntilStill(WidgetTester tester, String tooltip) async {
  for (var i = 0; i < 40; i++) {
    final buttons = _zoomButtons(tester);
    final canMove = tooltip == AppStrings.zoomIn
        ? buttons.canZoomIn
        : buttons.canZoomOut;
    if (!canMove) return;
    await tester.tap(find.byTooltip(tooltip));
    await tester.pump();
  }
  fail('$tooltip never reached a limit');
}

Marker? _positionMarker(WidgetTester tester) => tester
    .widgetList<MarkerLayer>(find.byType(MarkerLayer))
    .expand((layer) => layer.markers)
    .where((marker) => marker.key == const ValueKey('position'))
    .firstOrNull;

/// The map message on screen, leaving out the invisible one that keeps
/// room for it.
final _shownMessage = find.byWidgetPredicate(
  (widget) => widget is MapMessage && widget.text.trim().isNotEmpty,
);

/// Lets a map message run out, so no timer is left when the test ends.
Future<void> _waitForMessageToClear(WidgetTester tester) async {
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the map, the signal and every button', (tester) async {
    await _pumpMap(tester);

    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text(AppStrings.gpsSignalGood), findsOneWidget);
    for (final label in [
      AppStrings.myPosition,
      AppStrings.layers,
      AppStrings.goTo,
    ]) {
      expect(find.text(label), findsOneWidget, reason: label);
    }
    expect(find.byTooltip(AppStrings.zoomIn), findsOneWidget);
    expect(find.byTooltip(AppStrings.zoomOut), findsOneWidget);
  });

  testWidgets('draws and labels each sample field', (tester) async {
    await _pumpMap(tester);

    final polygons = tester
        .widget<PolygonLayer>(find.byType(PolygonLayer))
        .polygons;
    expect(polygons, hasLength(sampleFields.length));
    expect(find.text('Field 1 (Cocoa)'), findsOneWidget);
    expect(find.text('Field 2 (Coffee)'), findsOneWidget);
  });

  testWidgets('starts with every field in view', (tester) async {
    await _pumpMap(tester);

    final visible = _camera(tester).visibleBounds;
    for (final field in sampleFields) {
      for (final corner in field.ring) {
        expect(visible.contains(corner), isTrue, reason: '$corner');
      }
    }
  });

  testWidgets('the position marker appears and follows the agent', (
    tester,
  ) async {
    final positions = await _pumpMap(tester);
    expect(_positionMarker(tester), isNull);
    expect(find.text(AppStrings.youAreHere), findsNothing);

    // Between the two fields, clear of both labels.
    positions.emit(const LatLng(0, 0));
    await tester.pump();

    expect(_positionMarker(tester)?.point, const LatLng(0, 0));
    expect(find.text(AppStrings.youAreHere), findsOneWidget);

    positions.emit(const LatLng(0.0003, -0.0002));
    await tester.pump();

    expect(_positionMarker(tester)?.point, const LatLng(0.0003, -0.0002));
  });

  // The pill under the dot used to sit on top of field labels, hiding the
  // field names the agent navigates by.
  group('the You are here label', () {
    /// Puts the agent just above Field 1's label, so that at the current
    /// zoom the pill under the dot lands right on the field label.
    Future<void> standOnFieldLabel(
      WidgetTester tester,
      FakePositionSource positions,
    ) async {
      final camera = _camera(tester);
      final label = camera.latLngToScreenOffset(
        labelPointOf(sampleFields.first.ring),
      );
      // The pill's center sits this far below the dot.
      const pillBelowDot = 47.0;
      positions.emit(
        camera.screenOffsetToLatLng(label - const Offset(0, pillBelowDot)),
      );
      await tester.pump();
    }

    testWidgets('hides rather than cover a field label', (tester) async {
      final positions = await _pumpMap(tester);

      await standOnFieldLabel(tester, positions);

      expect(_positionMarker(tester), isNotNull);
      expect(find.text(AppStrings.youAreHere), findsNothing);
      expect(find.text('Field 1 (Cocoa)'), findsOneWidget);
    });

    testWidgets('screen readers still hear it when it is hidden', (
      tester,
    ) async {
      final positions = await _pumpMap(tester);

      await standOnFieldLabel(tester, positions);

      // Map labels reach screen readers merged into one, so look for the
      // words inside it.
      expect(
        find.bySemanticsLabel(RegExp(AppStrings.youAreHere)),
        findsOneWidget,
      );
    });

    testWidgets('comes back once zooming in moves the labels apart', (
      tester,
    ) async {
      final positions = await _pumpMap(tester);
      await standOnFieldLabel(tester, positions);
      expect(find.text(AppStrings.youAreHere), findsNothing);

      // Zoom in around the label, as a pinch there would, so both labels
      // stay on screen.
      final controller = _controller(tester);
      controller.move(
        labelPointOf(sampleFields.first.ring),
        controller.camera.zoom + 2,
      );
      await tester.pump();

      expect(find.text(AppStrings.youAreHere), findsOneWidget);
    });
  });

  testWidgets('My position brings the map back to the agent', (tester) async {
    final positions = await _pumpMap(tester);
    const agent = LatLng(-0.002, -0.002);
    positions.emit(agent);
    await tester.pump();
    expect(_camera(tester).center, isNot(agent));

    await tester.tap(find.text(AppStrings.myPosition));
    await tester.pump();

    expect(_camera(tester).center.latitude, closeTo(agent.latitude, 1e-9));
    expect(_camera(tester).center.longitude, closeTo(agent.longitude, 1e-9));
    expect(_camera(tester).zoom, greaterThanOrEqualTo(MapScreen.positionZoom));
  });

  testWidgets('My position before any fix says it is still looking', (
    tester,
  ) async {
    await _pumpMap(tester);

    await tester.tap(find.text(AppStrings.myPosition));
    await tester.pump();

    expect(find.text(AppStrings.lookingForPosition), findsOneWidget);
    await _waitForMessageToClear(tester);
  });

  testWidgets('+ and - zoom one step', (tester) async {
    await _pumpMap(tester);
    final start = _camera(tester).zoom;

    await tester.tap(find.byTooltip(AppStrings.zoomIn));
    await tester.pump();
    expect(_camera(tester).zoom, closeTo(start + 1, 1e-9));

    await tester.tap(find.byTooltip(AppStrings.zoomOut));
    await tester.pump();
    expect(_camera(tester).zoom, closeTo(start, 1e-9));
  });

  group('at a zoom limit', () {
    testWidgets('- stops, dims, and says the map is fully zoomed out', (
      tester,
    ) async {
      await _pumpMap(tester);
      expect(_zoomButtons(tester).canZoomOut, isTrue);

      await _tapUntilStill(tester, AppStrings.zoomOut);
      final min = _camera(tester).zoom;
      expect(_zoomButtons(tester).canZoomOut, isFalse);
      expect(_zoomButtons(tester).canZoomIn, isTrue);

      await tester.tap(find.byTooltip(AppStrings.zoomOut));
      await tester.pump();

      expect(_camera(tester).zoom, min);
      expect(find.text(AppStrings.zoomOutLimit), findsOneWidget);
      await _waitForMessageToClear(tester);
    });

    testWidgets('+ stops, dims, and says the map is fully zoomed in', (
      tester,
    ) async {
      await _pumpMap(tester);
      expect(_zoomButtons(tester).canZoomIn, isTrue);

      await _tapUntilStill(tester, AppStrings.zoomIn);
      final max = _camera(tester).zoom;
      expect(_zoomButtons(tester).canZoomIn, isFalse);
      expect(_zoomButtons(tester).canZoomOut, isTrue);

      await tester.tap(find.byTooltip(AppStrings.zoomIn));
      await tester.pump();

      expect(_camera(tester).zoom, max);
      expect(find.text(AppStrings.zoomInLimit), findsOneWidget);
      await _waitForMessageToClear(tester);
    });

    testWidgets('pinching to the limit dims the button too', (tester) async {
      await _pumpMap(tester);
      final controller = _controller(tester);

      // A move through the controller raises the same camera event as a
      // pinch, without simulating two fingers.
      controller.move(controller.camera.center, 100);
      await tester.pump();
      expect(_zoomButtons(tester).canZoomIn, isFalse);

      controller.move(controller.camera.center, 0);
      await tester.pump();
      expect(_zoomButtons(tester).canZoomIn, isTrue);
      expect(_zoomButtons(tester).canZoomOut, isFalse);
    });

    testWidgets('a step that would pass the limit lands on it', (tester) async {
      await _pumpMap(tester);
      await _tapUntilStill(tester, AppStrings.zoomIn);
      final max = _camera(tester).zoom;
      final controller = _controller(tester);

      // Half a level short of the limit, as a pinch can leave it.
      controller.move(controller.camera.center, max - 0.5);
      await tester.pump();
      expect(_zoomButtons(tester).canZoomIn, isTrue);

      await tester.tap(find.byTooltip(AppStrings.zoomIn));
      await tester.pump();

      expect(_camera(tester).zoom, max);
      expect(_zoomButtons(tester).canZoomIn, isFalse);
      expect(find.text(AppStrings.zoomInLimit), findsNothing);
    });
  });

  testWidgets('Layers says it is not ready yet', (tester) async {
    await _pumpMap(tester);

    await tester.tap(find.text(AppStrings.layers));
    await tester.pump();

    expect(find.text(AppStrings.notReadyYet), findsOneWidget);
    expect(tester.takeException(), isNull);
    await _waitForMessageToClear(tester);
  });

  group('Go to', () {
    /// Zooms right in on [corner] of the campaign area, as far off as the
    /// map edge allows, so [awayFrom] is out of view.
    Future<void> wanderOff(
      WidgetTester tester, {
      required LatLng corner,
      required LatLng awayFrom,
    }) async {
      _controller(tester).move(corner, 19);
      await tester.pump();
      expect(_camera(tester).visibleBounds.contains(awayFrom), isFalse);
    }

    void expectAllInView(WidgetTester tester, Iterable<LatLng> points) {
      final visible = _camera(tester).visibleBounds;
      for (final point in points) {
        expect(visible.contains(point), isTrue, reason: '$point');
      }
    }

    testWidgets('brings the whole campaign map back into view', (tester) async {
      await _pumpMap(tester, basemap: const FakeBasemapSource());
      await wanderOff(
        tester,
        corner: sampleMapBounds.northEast,
        awayFrom: sampleMapBounds.southWest,
      );

      await tester.tap(find.text(AppStrings.goTo));
      await tester.pump();

      expectAllInView(tester, [
        sampleMapBounds.southWest,
        sampleMapBounds.northEast,
      ]);
    });

    testWidgets('shows the fields when the map file has no area', (
      tester,
    ) async {
      await _pumpMap(tester);
      await wanderOff(
        tester,
        corner: sampleFields.first.ring[2],
        awayFrom: sampleFields.last.ring.first,
      );

      await tester.tap(find.text(AppStrings.goTo));
      await tester.pump();

      expectAllInView(tester, [for (final f in sampleFields) ...f.ring]);
    });

    testWidgets('says so when there is no campaign map at all', (tester) async {
      await _pumpMap(tester, fields: const FakeFieldsSource([]));

      await tester.tap(find.text(AppStrings.goTo));
      await tester.pump();

      expect(find.text(AppStrings.noCampaignMap), findsOneWidget);
      expect(tester.takeException(), isNull);
      await _waitForMessageToClear(tester);
    });
  });

  // Regression: on a real phone a hard pan carried the view off the
  // campaign map, the plain background looked the same as the map's own
  // ground, and the map seemed to have disappeared.
  group('the campaign map stays in reach', () {
    /// Checks that, across and down the screen, the campaign map fills at
    /// least [MapScreen.minMapOnScreen] of the view, or all of the map when
    /// it is smaller than that.
    void expectMapInView(WidgetTester tester, {String? reason}) {
      final camera = _camera(tester);
      final view = camera.visibleBounds;
      final map = sampleMapBounds;
      // The map rounds the view to whole pixels, so allow two of them.
      final slackAcross = 2 * (view.east - view.west) / camera.size.width;
      final slackDown = 2 * (view.north - view.south) / camera.size.height;
      final across =
          math.min(view.east, map.east) - math.max(view.west, map.west);
      final down =
          math.min(view.north, map.north) - math.max(view.south, map.south);
      final needAcross = math.min(
        MapScreen.minMapOnScreen * (view.east - view.west),
        map.east - map.west,
      );
      final needDown = math.min(
        MapScreen.minMapOnScreen * (view.north - view.south),
        map.north - map.south,
      );
      expect(
        across,
        greaterThanOrEqualTo(needAcross - slackAcross),
        reason: reason,
      );
      expect(down, greaterThanOrEqualTo(needDown - slackDown), reason: reason);
    }

    // The first limit stopped the view's center at the map's edge. Zoomed
    // in, that halted the agent while map ground was still on screen past
    // it, so they couldn't see where the campaign map ends.
    testWidgets('zoomed in, a drag brings the map edge well into view', (
      tester,
    ) async {
      await _pumpMap(tester, basemap: const FakeBasemapSource());
      await _tapUntilStill(tester, AppStrings.zoomIn);

      for (var i = 0; i < 80; i++) {
        await tester.drag(find.byType(FlutterMap), const Offset(-300, 0));
        await tester.pump();
      }
      await tester.pumpAndSettle();

      // Past the east edge, all but the kept share of the screen is beyond
      // the map, so the edge sits near the left of the view.
      final view = _camera(tester).visibleBounds;
      final mapShare =
          (sampleMapBounds.east - view.west) / (view.east - view.west);
      expect(mapShare, closeTo(MapScreen.minMapOnScreen, 0.01));
    });

    // How far the agent can pan must depend on the campaign's size, never
    // on how far they have zoomed in.
    testWidgets('zoomed all the way in, a large campaign can be crossed', (
      tester,
    ) async {
      final campaign = LatLngBounds(
        const LatLng(-0.1, -0.1),
        const LatLng(0.1, 0.1),
      );
      await _pumpMap(tester, basemap: FakeBasemapSource(bounds: campaign));
      await _tapUntilStill(tester, AppStrings.zoomIn);
      final screensAcross =
          (campaign.east - campaign.west) /
          (_camera(tester).visibleBounds.east -
              _camera(tester).visibleBounds.west);
      expect(screensAcross, greaterThan(100));

      for (var i = 0; i < 100; i++) {
        final before = _camera(tester).center;
        await tester.drag(find.byType(FlutterMap), const Offset(-20000, 0));
        await tester.pump();
        if (_camera(tester).center == before) break;
      }
      await tester.pumpAndSettle();

      final view = _camera(tester).visibleBounds;
      final mapShare = (campaign.east - view.west) / (view.east - view.west);
      expect(mapShare, closeTo(MapScreen.minMapOnScreen, 0.01));
    });

    // Tiles are whole squares, so they reach past the bounds the file
    // records. Zoomed in, that overhang was wider than the room left past
    // the edge, so the agent stopped with map ground still filling the
    // screen, as if the view were cut short.
    testWidgets('ground past the recorded edge is covered at every zoom', (
      tester,
    ) async {
      await _pumpMap(tester, basemap: const FakeBasemapSource());

      void expectEdgeCovered(String reason) {
        final cover = tester
            .widgetList<PolygonLayer>(find.byType(PolygonLayer))
            .expand((layer) => layer.polygons)
            .where((polygon) => polygon.holePointsList?.length == 1)
            .single;
        final hole = LatLngBounds.fromPoints(cover.holePointsList!.single);
        final outside = LatLngBounds.fromPoints(cover.points);
        expect(hole, sampleMapBounds, reason: reason);
        expect(cover.color, AppColors.navyTint, reason: reason);
        expect(
          outside.containsBounds(_camera(tester).visibleBounds),
          isTrue,
          reason: reason,
        );
      }

      expectEdgeCovered('at the starting view');

      await _tapUntilStill(tester, AppStrings.zoomIn);
      for (var i = 0; i < 80; i++) {
        await tester.drag(find.byType(FlutterMap), const Offset(-300, -300));
        await tester.pump();
      }
      await tester.pumpAndSettle();
      expectEdgeCovered('zoomed in at the corner of the map');

      await _tapUntilStill(tester, AppStrings.zoomOut);
      expectEdgeCovered('zoomed out');
    });

    testWidgets('long drags in every direction stop at the map edge', (
      tester,
    ) async {
      await _pumpMap(tester, basemap: const FakeBasemapSource());
      final map = find.byType(FlutterMap);

      for (final drag in const [
        Offset(-3000, 0),
        Offset(0, -3000),
        Offset(3000, 0),
        Offset(3000, 0),
        Offset(0, 3000),
        Offset(0, 3000),
      ]) {
        await tester.drag(map, drag);
        await tester.pumpAndSettle();
        expectMapInView(tester, reason: 'after dragging $drag');
      }
    });

    testWidgets('a hard fling stops at the map edge', (tester) async {
      await _pumpMap(tester, basemap: const FakeBasemapSource());

      await tester.fling(
        find.byType(FlutterMap),
        const Offset(-600, -600),
        8000,
      );
      await tester.pumpAndSettle();

      expectMapInView(tester);
    });

    testWidgets('the ground past the map edge has its own color', (
      tester,
    ) async {
      await _pumpMap(tester, basemap: const FakeBasemapSource());

      final options = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .options;
      expect(options.backgroundColor, isNot(AppColors.page));
    });

    testWidgets('without a map file the background stays plain', (
      tester,
    ) async {
      await _pumpMap(tester);

      final options = tester
          .widget<FlutterMap>(find.byType(FlutterMap))
          .options;
      expect(options.backgroundColor, AppColors.page);
    });

    testWidgets('My position off the map says so and stays put', (
      tester,
    ) async {
      final positions = await _pumpMap(
        tester,
        basemap: const FakeBasemapSource(),
      );
      final before = _camera(tester).center;
      positions.emit(const LatLng(0.5, 0.5));
      await tester.pump();

      await tester.tap(find.text(AppStrings.myPosition));
      await tester.pump();

      expect(find.text(AppStrings.outsideCampaignMap), findsOneWidget);
      expect(_camera(tester).center, before);
      await _waitForMessageToClear(tester);
    });
  });

  // Messages used to appear in a snack bar over the bottom buttons, so for
  // a few seconds after a zoom-limit tap, My position couldn't be tapped.
  group('messages', () {
    /// Shows a message by tapping + at the closest zoom.
    Future<void> showZoomMessage(WidgetTester tester) async {
      await _tapUntilStill(tester, AppStrings.zoomIn);
      await tester.tap(find.byTooltip(AppStrings.zoomIn));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.zoomInLimit), findsOneWidget);
    }

    for (final textScale in [1.0, 2.0]) {
      testWidgets('sit below the zoom buttons and above the bottom buttons '
          '(text at ${textScale * 100}%)', (tester) async {
        // A typical phone (411 x 914 dp).
        tester.view.physicalSize = const Size(1080, 2400);
        tester.view.devicePixelRatio = 2.625;
        tester.platformDispatcher.textScaleFactorTestValue = textScale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpMap(tester);

        await showZoomMessage(tester);

        final message = tester.getRect(_shownMessage);
        final zoom = tester.getRect(find.byType(ZoomButtons));
        final controls = tester.getRect(find.byType(MapControls));
        expect(message.top, greaterThanOrEqualTo(zoom.bottom));
        expect(message.bottom, lessThanOrEqualTo(controls.top));
        expect(tester.takeException(), isNull);
        await _waitForMessageToClear(tester);
      });
    }

    // Moving the buttons up to make room meant the next tap aimed at +
    // landed on − instead.
    testWidgets('leave the zoom buttons where they were', (tester) async {
      await _pumpMap(tester);
      await _tapUntilStill(tester, AppStrings.zoomIn);
      final before = tester.getRect(find.byType(ZoomButtons));

      await tester.tap(find.byTooltip(AppStrings.zoomIn));
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.zoomInLimit), findsOneWidget);

      expect(tester.getRect(find.byType(ZoomButtons)), before);
      await _waitForMessageToClear(tester);
      expect(tester.getRect(find.byType(ZoomButtons)), before);
    });

    testWidgets('leave My position free to tap', (tester) async {
      await _pumpMap(tester);
      await showZoomMessage(tester);

      await tester.tap(find.text(AppStrings.myPosition));
      await tester.pump();

      // No fix yet, so My position answers with its own message.
      expect(find.text(AppStrings.lookingForPosition), findsOneWidget);
      expect(find.text(AppStrings.zoomInLimit), findsNothing);
      await _waitForMessageToClear(tester);
    });

    testWidgets('go away after a few seconds', (tester) async {
      await _pumpMap(tester);
      await showZoomMessage(tester);

      await _waitForMessageToClear(tester);

      expect(_shownMessage, findsNothing);
    });

    testWidgets('screen readers announce them', (tester) async {
      await _pumpMap(tester);
      await showZoomMessage(tester);

      expect(
        tester.getSemantics(_shownMessage),
        isSemantics(isLiveRegion: true, label: AppStrings.zoomInLimit),
      );
      await _waitForMessageToClear(tester);
    });
  });

  group('when location is refused', () {
    testWidgets('a card explains how to turn it on', (tester) async {
      await _pumpMap(tester, access: LocationAccess.denied);

      expect(find.text(AppStrings.locationOff), findsOneWidget);
      expect(find.text(AppStrings.turnOnLocation), findsOneWidget);
    });

    testWidgets('Turn on location asks again after a plain refusal', (
      tester,
    ) async {
      final positions = await _pumpMap(tester, access: LocationAccess.denied);
      expect(positions.accessRequests, 1);

      positions.access = LocationAccess.granted;
      await tester.tap(find.text(AppStrings.turnOnLocation));
      await tester.pumpAndSettle();

      expect(positions.accessRequests, 2);
      expect(find.text(AppStrings.locationOff), findsNothing);
    });

    testWidgets('Turn on location opens settings after a final refusal', (
      tester,
    ) async {
      final positions = await _pumpMap(
        tester,
        access: LocationAccess.deniedForever,
      );

      await tester.tap(find.text(AppStrings.turnOnLocation));
      await tester.pumpAndSettle();

      expect(positions.openedSettings, [LocationAccess.deniedForever]);
    });

    testWidgets('My position points to the card instead of searching', (
      tester,
    ) async {
      await _pumpMap(tester, access: LocationAccess.serviceOff);

      await tester.tap(find.text(AppStrings.myPosition));
      await tester.pump();

      // Once in the card, once in the snack bar.
      expect(find.text(AppStrings.locationOff), findsNWidgets(2));
      await _waitForMessageToClear(tester);
    });
  });

  group('inside the app', () {
    testWidgets('location is only requested once the Map tab opens', (
      tester,
    ) async {
      final positions = FakePositionSource();
      await pumpVCollectApp(
        tester,
        mapServices: fakeMapServices(positions: positions),
      );
      expect(positions.accessRequests, 0);

      await tapNavDestination(tester, AppStrings.mapTitle);

      expect(positions.accessRequests, 1);
    });

    testWidgets('location updates pause while another tab is open', (
      tester,
    ) async {
      final positions = FakePositionSource();
      await pumpVCollectApp(
        tester,
        mapServices: fakeMapServices(positions: positions),
      );
      await tapNavDestination(tester, AppStrings.mapTitle);
      expect(positions.isListening, isTrue);
      expect(positions.isPaused, isFalse);

      await tapNavDestination(tester, AppStrings.homeTitle);
      expect(positions.isPaused, isTrue);

      await tapNavDestination(tester, AppStrings.mapTitle);
      expect(positions.isPaused, isFalse);
      expect(positions.isListening, isTrue);
    });

    testWidgets('fits a phone at the largest text size', (tester) async {
      // A typical phone (411 x 914 dp) with the system font scale at 200%.
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.625;
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final positions = FakePositionSource(access: LocationAccess.denied);

      await pumpVCollectApp(
        tester,
        mapServices: fakeMapServices(positions: positions),
      );
      await tapNavDestination(tester, AppStrings.mapTitle);
      positions.emit(const LatLng(0, 0));
      await tester.pump();

      expect(tester.takeException(), isNull);
      expect(find.text(AppStrings.myPosition), findsOneWidget);
    });
  });
}
