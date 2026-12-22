import 'dart:async';

import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/map_links.dart';
import '../../core/route_service.dart';
import '../../core/theme.dart';

class LiveDirectionsMap extends StatefulWidget {
  const LiveDirectionsMap({
    super.key,
    required this.shopName,
    required this.shopAddress,
    required this.shopLocation,
  });

  final String shopName;
  final String shopAddress;
  final LatLng shopLocation;

  @override
  State<LiveDirectionsMap> createState() => _LiveDirectionsMapState();
}

class _LiveDirectionsMapState extends State<LiveDirectionsMap> {
  final _mapController = MapController();
  StreamSubscription<Position>? _positionSub;

  LatLng? _userLocation;
  LatLng? _lastRouteOrigin;
  RouteResult? _route;
  bool _locating = true;
  bool _routing = false;
  String? _locationError;
  String? _routeError;
  bool _fittedBounds = false;

  @override
  void initState() {
    super.initState();
    _startLocationTracking();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _startLocationTracking() async {
    setState(() {
      _locating = true;
      _locationError = null;
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (!mounted) return;
        setState(() {
          _locating = false;
          _locationError =
              'Location services are off. Enable GPS to see your live route.';
        });
        return;
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _locating = false;
          _locationError =
              'Location permission denied. Showing shop pin only.';
        });
        return;
      }

      final initial = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      if (!mounted) return;
      final origin = LatLng(initial.latitude, initial.longitude);
      setState(() {
        _userLocation = origin;
        _locating = false;
        _locationError = null;
      });
      _fitBoundsIfNeeded(origin);
      unawaited(_refreshRoute(origin));

      await _positionSub?.cancel();
      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          distanceFilter: 10,
        ),
      ).listen(
        (pos) {
          if (!mounted) return;
          final next = LatLng(pos.latitude, pos.longitude);
          setState(() {
            _userLocation = next;
            _locationError = null;
          });
          final lastOrigin = _lastRouteOrigin;
          if (lastOrigin == null ||
              Geolocator.distanceBetween(
                    lastOrigin.latitude,
                    lastOrigin.longitude,
                    next.latitude,
                    next.longitude,
                  ) >=
                  40) {
            unawaited(_refreshRoute(next));
          }
        },
        onError: (_) {
          if (!mounted) return;
          setState(() {
            _locationError = 'Live GPS updates paused. Showing last location.';
          });
        },
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationError = 'Could not get your location. Showing shop pin only.';
      });
    }
  }

  Future<void> _refreshRoute(LatLng origin) async {
    if (_routing) return;
    _lastRouteOrigin = origin;
    setState(() {
      _routing = true;
      _routeError = null;
    });
    try {
      final result = await fetchOsrmRoute(origin, widget.shopLocation);
      if (!mounted) return;
      setState(() {
        _route = result;
        _routeError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _route = null;
        _routeError =
            'Road route unavailable. Showing straight-line preview — use Google Maps for turn-by-turn directions.';
      });
    } finally {
      if (mounted) {
        setState(() => _routing = false);
      }
    }
  }

  void _fitBoundsIfNeeded(LatLng user) {
    if (_fittedBounds) return;
    _fittedBounds = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final bounds = LatLngBounds.fromPoints([user, widget.shopLocation]);
      _mapController.fitCamera(
        CameraFit.bounds(bounds: bounds, padding: const EdgeInsets.all(64)),
      );
    });
  }

  double? _straightLineKm() {
    final user = _userLocation;
    if (user == null) return null;
    return Geolocator.distanceBetween(
          user.latitude,
          user.longitude,
          widget.shopLocation.latitude,
          widget.shopLocation.longitude,
        ) /
        1000.0;
  }

  Widget _buildStatusLine(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    if (_locating) {
      return Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Finding your location…', style: textTheme.bodyMedium),
          ),
        ],
      );
    }
    if (_locationError != null && _userLocation == null) {
      return Text(
        _locationError!,
        style: textTheme.bodyMedium?.copyWith(color: LastBiteColors.error),
      );
    }
    if (_routing) {
      return Row(
        children: [
          const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text('Calculating road route…', style: textTheme.bodyMedium),
          ),
        ],
      );
    }
    final route = _route;
    if (route != null) {
      final mins = route.durationMin < 1
          ? '< 1'
          : route.durationMin.round().toString();
      return Text(
        '${route.distanceKm.toStringAsFixed(1)} km · $mins min drive',
        style: textTheme.titleSmall?.copyWith(
          color: Theme.of(context).colorScheme.primary,
          fontWeight: FontWeight.w600,
        ),
      );
    }
    final straight = _straightLineKm();
    if (straight != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Approx. ${straight.toStringAsFixed(1)} km straight line',
            style: textTheme.titleSmall,
          ),
          if (_routeError != null)
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Text(_routeError!, style: textTheme.bodySmall),
            ),
        ],
      );
    }
    return const SizedBox.shrink();
  }

  @override
  Widget build(BuildContext context) {
    final user = _userLocation;
    final routePoints = _route?.points;
    final polylines = <Polyline>[
      if (routePoints != null && routePoints.length >= 2)
        Polyline(
          points: routePoints,
          color: LastBiteColors.leaf,
          strokeWidth: 5,
        )
      else if (user != null)
        Polyline(
          points: [user, widget.shopLocation],
          color: LastBiteColors.leaf.withValues(alpha: 0.65),
          strokeWidth: 3.5,
        ),
    ];

    return Scaffold(
      appBar: AppBar(title: Text(widget.shopName)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: FlutterMap(
                mapController: _mapController,
                options: MapOptions(
                  initialCenter: widget.shopLocation,
                  initialZoom: 15,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.lastbite.app.lastbite',
                  ),
                  if (polylines.isNotEmpty) PolylineLayer(polylines: polylines),
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: widget.shopLocation,
                        width: 48,
                        height: 48,
                        alignment: Alignment.topCenter,
                        child: const Icon(
                          Icons.location_pin,
                          size: 46,
                          color: LastBiteColors.leaf,
                        ),
                      ),
                      if (user != null)
                        Marker(
                          point: user,
                          width: 24,
                          height: 24,
                          child: Container(
                            decoration: BoxDecoration(
                              color: const Color(0xFF1A73E8),
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 3),
                              boxShadow: const [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                  SimpleAttributionLayer(
                    builder: (_) => const Text('© OpenStreetMap contributors'),
                  ),
                ],
              ),
            ),
            Material(
              elevation: 4,
              color: Theme.of(context).colorScheme.surface,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      widget.shopName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    if (widget.shopAddress.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        widget.shopAddress,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 8),
                    _buildStatusLine(context),
                    if (_locationError != null && _userLocation != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        _locationError!,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        OutlinedButton.icon(
                          onPressed: _locating
                              ? null
                              : () {
                                  if (_userLocation != null) {
                                    _mapController.move(_userLocation!, 16);
                                  } else {
                                    _startLocationTracking();
                                  }
                                },
                          icon: const Icon(Icons.my_location),
                          label: const Text('My location'),
                        ),
                        if (user != null)
                          OutlinedButton.icon(
                            onPressed: _routing
                                ? null
                                : () => _refreshRoute(user),
                            icon: const Icon(Icons.refresh),
                            label: const Text('Refresh route'),
                          ),
                        FilledButton.icon(
                          onPressed: () async {
                            final opened = await openMap(
                              shopDirectionsUri(
                                widget.shopLocation.latitude,
                                widget.shopLocation.longitude,
                              ),
                            );
                            if (!opened && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Could not open Google Maps. Try again later.',
                                  ),
                                ),
                              );
                            }
                          },
                          icon: const Icon(Icons.directions_outlined),
                          label: const Text('Google Maps'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
