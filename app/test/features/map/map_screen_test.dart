import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';
import 'package:vcollect/features/map/basemap_source.dart';
import 'package:vcollect/features/map/data/sample_field.dart';
import 'package:vcollect/features/map/map_screen.dart';
import 'package:vcollect/features/map/position_source.dart';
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
    .widget<MarkerLayer>(find.byType(MarkerLayer))
    .markers
    .where((marker) => marker.key == const ValueKey('position'))
    .firstOrNull;

/// Lets a snack bar run out, so no timer is left when the test ends.
Future<void> _dismissSnackBar(WidgetTester tester) async {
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

    positions.emit(const LatLng(0.002, 0.002));
    await tester.pump();

    expect(_positionMarker(tester)?.point, const LatLng(0.002, 0.002));
    expect(find.text(AppStrings.youAreHere), findsOneWidget);

    positions.emit(const LatLng(0.0021, 0.0025));
    await tester.pump();

    expect(_positionMarker(tester)?.point, const LatLng(0.0021, 0.0025));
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
    await _dismissSnackBar(tester);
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
      await _dismissSnackBar(tester);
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
      await _dismissSnackBar(tester);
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
    await _dismissSnackBar(tester);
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
      await _dismissSnackBar(tester);
    });
  });

  // Regression: on a real phone a hard pan carried the view off the
  // campaign map, the plain background looked the same as the map's own
  // ground, and the map seemed to have disappeared.
  group('the campaign map stays in reach', () {
    bool centerOnMap(WidgetTester tester) =>
        sampleMapBounds.contains(_camera(tester).center);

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
        expect(centerOnMap(tester), isTrue, reason: 'after dragging $drag');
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

      expect(centerOnMap(tester), isTrue);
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
      await _dismissSnackBar(tester);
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
      await _dismissSnackBar(tester);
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
