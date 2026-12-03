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
      minZoom: 14,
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

  group('KeepMapInView', () {
    final map = LatLngBounds(
      const LatLng(-0.01, -0.01),
      const LatLng(0.01, 0.01),
    );
    final constraint = KeepMapInView(bounds: map, keep: 0.25);

    MapCamera cameraAt(LatLng center, {double zoom = 17}) => MapCamera(
      crs: const Epsg3857(),
      center: center,
      zoom: zoom,
      rotation: 0,
      nonRotatedSize: const Size(400, 800),
    );

    test('leaves a camera over the map where it is', () {
      final camera = cameraAt(const LatLng(0.005, -0.005));
      expect(constraint.constrain(camera), same(camera));
    });

    test('lets the edge come past the middle of the screen', () {
      // Centered on the east edge: half the screen is past the map.
      final camera = cameraAt(const LatLng(0, 0.01));
      expect(constraint.constrain(camera), same(camera));
    });

    test('stops when the map fills only the kept share', () {
      final constrained = constraint.constrain(cameraAt(const LatLng(0, 5)));
      final view = constrained.visibleBounds;
      final share = (map.east - view.west) / (view.east - view.west);
      expect(share, closeTo(0.25, 0.01));
      expect(constrained.center.latitude, closeTo(0, 1e-9));
    });

    test('keeps the whole map on screen when it is smaller than the share', () {
      final constrained = constraint.constrain(
        cameraAt(const LatLng(-5, -5), zoom: 12),
      );
      final view = constrained.visibleBounds;
      expect(view.containsBounds(map), isTrue);
    });
  });

  group('edgeCoverAround', () {
    final map = LatLngBounds(const LatLng(-1, -1), const LatLng(1, 1));

    test('reaches a view past the map with room to spare', () {
      final view = LatLngBounds(const LatLng(0, 0.5), const LatLng(0.2, 1.5));
      final cover = edgeCoverAround(map, view: view);

      expect(cover.containsBounds(map), isTrue);
      expect(cover.containsBounds(view), isTrue);
      expect(cover.east, closeTo(1.5 + 1, 1e-9));
      expect(cover.north, closeTo(1 + 0.2, 1e-9));
    });

    // A world-sized shape stopped drawing when zoomed in, so the cover
    // must shrink with the view.
    test('stays close to the map when zoomed in', () {
      final view = LatLngBounds(
        const LatLng(0.999, 0.999),
        const LatLng(1.0005, 1.0005),
      );
      final cover = edgeCoverAround(map, view: view);

      expect(cover.east - map.east, lessThan(0.01));
      expect(cover.north - map.north, lessThan(0.01));
    });

    test('never runs past the edge of the world', () {
      final view = LatLngBounds(const LatLng(-80, -170), const LatLng(80, 170));
      final cover = edgeCoverAround(map, view: view);

      expect(cover.south, -90);
      expect(cover.west, -180);
      expect(cover.north, 90);
      expect(cover.east, 180);
    });
  });

  group('fieldLabelScale', () {
    const label = Size(100, 20);

    test('keeps a label that fits its field at full size', () {
      expect(fieldLabelScale(label: label, field: const Size(200, 100)), 1);
    });

    test('shrinks a label to the width of its field', () {
      expect(
        fieldLabelScale(label: label, field: const Size(80, 100)),
        closeTo(0.8, 1e-9),
      );
    });

    test('shrinks a label to the height of a flat field', () {
      expect(
        fieldLabelScale(label: label, field: const Size(200, 15)),
        closeTo(0.75, 1e-9),
      );
    });

    test('gives no scale when the label would be too small to read', () {
      final tooNarrow = label.width * minFieldLabelScale - 1;
      expect(
        fieldLabelScale(label: label, field: Size(tooNarrow, 100)),
        isNull,
      );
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
