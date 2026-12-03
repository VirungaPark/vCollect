import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:vcollect/features/map/basemap_source.dart';
import 'package:vcollect/features/map/data/sample_field.dart';
import 'package:vcollect/features/map/map_geometry.dart';

void main() {
  group('boundsOf', () {
    test('covers every corner of every field', () {
      final bounds = boundsOf(const [
        SampleField(ring: [LatLng(0, 0), LatLng(0, 1), LatLng(1, 1)]),
        SampleField(ring: [LatLng(-2, -3), LatLng(-1, -3), LatLng(-1, -2)]),
      ])!;

      expect(bounds.south, -2);
      expect(bounds.west, -3);
      expect(bounds.north, 1);
      expect(bounds.east, 1);
    });

    test('is null when there are no fields', () {
      expect(boundsOf(const []), isNull);
    });
  });

  group('campaignBoundsOf', () {
    const fields = [
      SampleField(ring: [LatLng(0, 0), LatLng(0, 1), LatLng(1, 1)]),
    ];
    final mapBounds = LatLngBounds(const LatLng(-5, -5), const LatLng(5, 5));

    Basemap basemap({LatLngBounds? bounds}) => Basemap(
      tileProvider: _NoTiles(),
      minZoom: 12,
      maxZoom: 18,
      bounds: bounds,
    );

    test('uses the basemap bounds when the file has them', () {
      expect(
        campaignBoundsOf(
          basemap: basemap(bounds: mapBounds),
          fields: fields,
        ),
        mapBounds,
      );
    });

    test('falls back to the fields when the basemap has no bounds', () {
      expect(
        campaignBoundsOf(basemap: basemap(), fields: fields),
        boundsOf(fields),
      );
    });

    test('falls back to the fields when there is no basemap', () {
      expect(campaignBoundsOf(fields: fields), boundsOf(fields));
    });

    test('is null with neither a basemap nor fields', () {
      expect(campaignBoundsOf(fields: const []), isNull);
    });
  });

  test('labelPointOf averages the corners', () {
    final point = labelPointOf(const [
      LatLng(0, 0),
      LatLng(0, 2),
      LatLng(2, 2),
      LatLng(2, 0),
    ]);

    expect(point, const LatLng(1, 1));
  });
}

class _NoTiles extends TileProvider {
  @override
  ImageProvider getImage(TileCoordinates coordinates, TileLayer options) =>
      throw UnimplementedError('These tests draw no tiles');
}
