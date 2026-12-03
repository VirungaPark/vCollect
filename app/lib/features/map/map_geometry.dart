import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import 'basemap_source.dart';
import 'data/sample_field.dart';

/// The smallest box holding every corner of [fields], or null when there
/// are none.
LatLngBounds? boundsOf(Iterable<SampleField> fields) {
  final points = [for (final field in fields) ...field.ring];
  return points.isEmpty ? null : LatLngBounds.fromPoints(points);
}

/// The area Go to brings back into view: what the basemap covers, or the
/// fields when the map file doesn't say. Null when there is neither.
///
/// The basemap comes first because it is the whole campaign map; fitting
/// only the fields could leave mapped ground the agent needs off screen.
LatLngBounds? campaignBoundsOf({
  Basemap? basemap,
  required Iterable<SampleField> fields,
}) => basemap?.bounds ?? boundsOf(fields);

/// Lets the camera go past the edge of [bounds] until the map fills only
/// [keep] of the screen's width or height, and no further.
@immutable
class KeepMapInView extends CameraConstraint {
  const KeepMapInView({required this.bounds, required this.keep});

  final LatLngBounds bounds;

  /// Share of the screen, from 0 to 0.5, the map keeps at the limit.
  final double keep;

  @override
  MapCamera constrain(MapCamera camera) {
    final size = camera.size;
    // Before the first layout the camera has no real size to measure by.
    if (size.width <= 0 || size.height <= 0) return camera;

    final sw = camera.projectAtZoom(bounds.southWest);
    final ne = camera.projectAtZoom(bounds.northEast);
    final slackX = size.width * (0.5 - keep);
    final slackY = size.height * (0.5 - keep);
    final center = camera.projectAtZoom(camera.center);
    final clamped = Offset(
      center.dx.clamp(
        math.min(sw.dx, ne.dx) - slackX,
        math.max(sw.dx, ne.dx) + slackX,
      ),
      center.dy.clamp(
        math.min(sw.dy, ne.dy) - slackY,
        math.max(sw.dy, ne.dy) + slackY,
      ),
    );
    if (clamped == center) return camera;
    return camera.withPosition(center: camera.unprojectAtZoom(clamped));
  }

  @override
  bool operator ==(Object other) =>
      other is KeepMapInView && other.bounds == bounds && other.keep == keep;

  @override
  int get hashCode => Object.hash(bounds, keep);
}

/// The outer edge of the cover drawn past the edge of [map]: everything in
/// [view], with a view's width and height to spare on every side. Sized from the view, not the whole world
LatLngBounds edgeCoverAround(LatLngBounds map, {required LatLngBounds view}) {
  final spareLat = view.north - view.south;
  final spareLon = view.east - view.west;
  return LatLngBounds(
    LatLng(
      math.max(-90, math.min(map.south, view.south) - spareLat),
      math.max(-180, math.min(map.west, view.west) - spareLon),
    ),
    LatLng(
      math.min(90, math.max(map.north, view.north) + spareLat),
      math.min(180, math.max(map.east, view.east) + spareLon),
    ),
  );
}

/// The smallest share of its full size a field label shrinks to. Below this
/// the 13 px text drops under about 9 px, too small to read outdoors.
const minFieldLabelScale = 0.7;

/// How much to shrink a field label of size [label] so it stays inside a
/// field that takes [field] on screen: 1 when it already fits, or null when
/// it would have to drop below [minFieldLabelScale].
double? fieldLabelScale({required Size label, required Size field}) {
  final scale = math.min(
    1.0,
    math.min(field.width / label.width, field.height / label.height),
  );
  return scale < minFieldLabelScale ? null : scale;
}

/// Where to put a field's label: the average of its corners.
///
/// Fine for the convex sample fields. Real fields can be concave, where
/// this point may fall outside; switch to a pole-of-inaccessibility
/// search then.
LatLng labelPointOf(List<LatLng> ring) {
  assert(ring.isNotEmpty, 'A field needs at least one corner');
  var lat = 0.0;
  var lon = 0.0;
  for (final point in ring) {
    lat += point.latitude;
    lon += point.longitude;
  }
  return LatLng(lat / ring.length, lon / ring.length);
}
