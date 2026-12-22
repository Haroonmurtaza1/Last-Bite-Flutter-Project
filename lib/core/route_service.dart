import 'dart:convert';
import 'dart:io';

import 'package:latlong2/latlong.dart';

class RouteResult {
  const RouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMin,
  });

  final List<LatLng> points;
  final double distanceKm;
  final double durationMin;
}

Uri osrmRouteUri(LatLng origin, LatLng destination) => Uri.https(
  'router.project-osrm.org',
  '/route/v1/driving/'
      '${origin.longitude},${origin.latitude};'
      '${destination.longitude},${destination.latitude}',
  {'overview': 'full', 'geometries': 'geojson'},
);

RouteResult parseOsrmRoute(Map<String, dynamic> payload) {
  final routes = payload['routes'];
  if (routes is! List || routes.isEmpty) {
    throw const FormatException('No driving route returned.');
  }
  final first = routes.first;
  if (first is! Map) {
    throw const FormatException('Invalid route entry.');
  }
  final geometry = first['geometry'];
  if (geometry is! Map) {
    throw const FormatException('Missing route geometry.');
  }
  final coordinates = geometry['coordinates'];
  if (coordinates is! List || coordinates.isEmpty) {
    throw const FormatException('Route has no coordinates.');
  }
  final points = <LatLng>[];
  for (final pair in coordinates) {
    if (pair is! List || pair.length < 2) {
      throw const FormatException('Invalid route coordinate.');
    }
    final lng = pair[0];
    final lat = pair[1];
    if (lng is! num || lat is! num || !lng.isFinite || !lat.isFinite) {
      throw const FormatException('Non-numeric route coordinate.');
    }
    points.add(LatLng(lat.toDouble(), lng.toDouble()));
  }
  final distanceMeters = first['distance'];
  final durationSeconds = first['duration'];
  if (distanceMeters is! num || durationSeconds is! num) {
    throw const FormatException('Missing route distance or duration.');
  }
  return RouteResult(
    points: points,
    distanceKm: distanceMeters.toDouble() / 1000.0,
    durationMin: durationSeconds.toDouble() / 60.0,
  );
}

Future<RouteResult> fetchOsrmRoute(LatLng origin, LatLng destination) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 10);
  try {
    final request = await client
        .getUrl(osrmRouteUri(origin, destination))
        .timeout(const Duration(seconds: 10));
    request.headers.set(HttpHeaders.userAgentHeader, 'com.lastbite.app.lastbite');
    final response = await request.close().timeout(const Duration(seconds: 10));
    if (response.statusCode != HttpStatus.ok) {
      throw HttpException(
        'Route server returned HTTP ${response.statusCode}.',
      );
    }
    final body = await response
        .transform(utf8.decoder)
        .join()
        .timeout(const Duration(seconds: 10));
    final decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Unexpected route response format.');
    }
    return parseOsrmRoute(decoded);
  } finally {
    client.close(force: true);
  }
}
