import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_map_dragmarker/flutter_map_dragmarker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

class ShopPinPicker extends StatefulWidget {
  const ShopPinPicker({super.key, this.initial});
  final LatLng? initial;
  @override
  State<ShopPinPicker> createState() => _ShopPinPickerState();
}

class _ShopPinPickerState extends State<ShopPinPicker> {
  late LatLng point = widget.initial ?? const LatLng(31.5204, 74.3587);
  final controller = MapController();
  bool locating = false;

  Future<void> locate() async {
    setState(() => locating = true);
    try {
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception(
          'Location permission denied. Drag the pin to the shop instead.',
        );
      }
      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      setState(() => point = LatLng(position.latitude, position.longitude));
      controller.move(point, 16);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$error')));
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Set shop location')),
    body: SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Drag the pin to your shop entrance, then save its location.',
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: controller,
              options: MapOptions(
                initialCenter: point,
                initialZoom: 15,
                onTap: (_, location) => setState(() => point = location),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.lastbite.app.lastbite',
                ),
                DragMarkers(
                  markers: [
                    DragMarker(
                      point: point,
                      size: const Size(58, 58),
                      builder: (_, _, _) => const Icon(
                        Icons.location_pin,
                        size: 48,
                        color: LastBiteColors.indigo,
                      ),
                      onDragEnd: (_, location) =>
                          setState(() => point = location),
                    ),
                  ],
                ),
                SimpleAttributionLayer(
                  builder: (_) => const Text('© OpenStreetMap contributors'),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                OutlinedButton.icon(
                  onPressed: locating ? null : locate,
                  icon: const Icon(Icons.my_location),
                  label: Text(
                    locating ? 'Getting location…' : 'Use current location',
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(point),
                    child: const Text('Save pin'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}
