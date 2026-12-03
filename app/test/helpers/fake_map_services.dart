import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:vcollect/features/map/basemap_source.dart';
import 'package:vcollect/features/map/data/sample_field.dart';
import 'package:vcollect/features/map/map_services.dart';
import 'package:vcollect/features/map/position_source.dart';

/// A GPS the test drives by hand with [emit].
class FakePositionSource implements PositionSource {
  FakePositionSource({this.access = LocationAccess.granted});

  /// What the next [requestAccess] answers.
  LocationAccess access;

  int accessRequests = 0;
  final openedSettings = <LocationAccess>[];

  // Single-subscription rather than broadcast, because only a
  // single-subscription controller reports whether its listener paused,
  // which is how tests check the GPS rests off the Map tab. Sync, so an
  // emitted position is on screen after a single pump.
  StreamController<LatLng>? _positions;

  /// Whether the screen is subscribed to positions right now.
  bool get isListening => _positions?.hasListener ?? false;

  /// Whether the screen has paused its subscription.
  bool get isPaused => _positions?.isPaused ?? false;

  /// Sends [position] to the screen. Dropped when nobody listens, like a
  /// GPS fix nobody asked for.
  void emit(LatLng position) {
    final positions = _positions;
    if (positions != null && positions.hasListener) positions.add(position);
  }

  @override
  Future<LocationAccess> requestAccess() async {
    accessRequests++;
    return access;
  }

  @override
  Future<void> openSettings(LocationAccess access) async =>
      openedSettings.add(access);

  @override
  Stream<LatLng> positions() {
    // A fresh controller per call, because the screen subscribes again
    // after a stream error and a single-subscription stream can't be
    // listened to twice.
    _positions?.close();
    final positions = StreamController<LatLng>(sync: true);
    _positions = positions;
    return positions.stream;
  }
}

/// No basemap, as when the file is missing; the map draws its background.
class NoBasemapSource implements BasemapSource {
  const NoBasemapSource();

  @override
  Future<Basemap?> load() async => null;
}

/// A basemap covering [bounds] ([sampleMapBounds] by default), standing in
/// for the MBTiles file, which widget tests can't open because SQLite needs
/// the device.
class FakeBasemapSource implements BasemapSource {
  const FakeBasemapSource({this.bounds});

  final LatLngBounds? bounds;

  @override
  Future<Basemap?> load() async => Basemap(
    tileProvider: _BlankTileProvider(),
    minZoom: 12,
    maxZoom: 18,
    bounds: bounds ?? sampleMapBounds,
  );
}

/// Synthetic campaign map area, the same square around 0°N 0°E that
/// `tool/generate_sample_mbtiles.py` writes, with both sample fields inside.
final sampleMapBounds = LatLngBounds(
  const LatLng(-0.009, -0.009),
  const LatLng(0.009, 0.009),
);

class _BlankTileProvider extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      MemoryImage(TileProvider.transparentImage);
}

class FakeFieldsSource implements FieldsSource {
  const FakeFieldsSource([this.fields = sampleFields]);

  final List<SampleField> fields;

  @override
  Future<List<SampleField>> load() async => fields;
}

/// Two synthetic square fields near 0°N 0°E.
const sampleFields = [
  SampleField(
    name: 'Field 1',
    crop: 'Cocoa',
    ring: [
      LatLng(0.001, 0.001),
      LatLng(0.001, 0.003),
      LatLng(0.003, 0.003),
      LatLng(0.003, 0.001),
    ],
  ),
  SampleField(
    name: 'Field 2',
    crop: 'Coffee',
    ring: [
      LatLng(-0.003, -0.003),
      LatLng(-0.003, -0.001),
      LatLng(-0.001, -0.001),
      LatLng(-0.001, -0.003),
    ],
  ),
];

MapServices fakeMapServices({
  FakePositionSource? positions,
  BasemapSource basemap = const NoBasemapSource(),
  FieldsSource fields = const FakeFieldsSource(),
}) => MapServices(
  positions: positions ?? FakePositionSource(),
  basemap: basemap,
  fields: fields,
);
