import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:geocoding/geocoding.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';
import 'package:latlong2/latlong.dart';

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/bag_image.dart';
import '../../core/map_links.dart';
import 'shop_pin_picker.dart';

class ShopDashboardSummary {
  const ShopDashboardSummary({
    required this.collectedSales,
    required this.collectedDonations,
    required this.estimatedIncomePkr,
    required this.originalValueSavedPkr,
  });

  final int collectedSales;
  final int collectedDonations;
  final int estimatedIncomePkr;
  final int originalValueSavedPkr;

  int get totalCollected => collectedSales + collectedDonations;

  static ShopDashboardSummary fromRecords({
    required Iterable<Map<String, dynamic>> slots,
    required Map<String, Map<String, dynamic>> bagsById,
  }) {
    var sales = 0;
    var donations = 0;
    var income = 0;
    var savedValue = 0;

    for (final slot in slots) {
      if (slot['status'] != 'collected') continue;
      final bagId = slot['bagId'] as String?;
      final bag = bagId == null ? null : bagsById[bagId];
      final price = (bag?['pricePkr'] as num?)?.toInt() ?? 0;
      final originalPrice = (bag?['originalPricePkr'] as num?)?.toInt() ?? 0;
      final mode = slot['mode'] as String?;
      if (mode == 'paid') {
        sales += 1;
        income += price;
        savedValue += originalPrice;
      } else if (mode == 'free') {
        donations += 1;
        savedValue += originalPrice;
      }
    }

    return ShopDashboardSummary(
      collectedSales: sales,
      collectedDonations: donations,
      estimatedIncomePkr: income,
      originalValueSavedPkr: savedValue,
    );
  }
}

class ShopHome extends ConsumerWidget {
  const ShopHome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('shops')
          .doc(uid)
          .snapshots(),
      builder: (context, shop) {
        if (shop.hasError) {
          return const _Info(
            'Could not load your shop. Check your connection.',
          );
        }
        if (!shop.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (!shop.data!.exists) return const _ShopProfile();
        final isDisabled = shop.data!.data()?['disabled'] == true;
        return DefaultTabController(
          length: 2,
          child: Column(
            children: [
              if (isDisabled)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Theme.of(
                      context,
                    ).colorScheme.error.withValues(alpha: 0.12),
                    border: Border.all(
                      color: Theme.of(context).colorScheme.error,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    'This shop is disabled by an admin. You cannot post new offers until it is re-enabled.',
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shop.data!.data()?['name'] as String? ??
                                'Your shop',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const Text(
                            'Give today’s extra food a second chance.',
                          ),
                          Text(shop.data!.data()?['address'] as String? ?? ''),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Edit shop',
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              _ShopProfile(existing: shop.data!.data()),
                        ),
                      ),
                      icon: const Icon(Icons.edit_outlined),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: isDisabled
                          ? null
                          : () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const _NewOffer(),
                              ),
                            ),
                      icon: const Icon(Icons.add),
                      label: const Text('Post bags'),
                    ),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const _PickupScanner(),
                        ),
                      ),
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan QR'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              const TabBar(
                tabs: [
                  Tab(text: 'Offers'),
                  Tab(text: 'Dashboard'),
                ],
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _ShopOffers(uid: uid),
                    _ShopDashboard(uid: uid),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ShopDashboard extends StatelessWidget {
  const _ShopDashboard({required this.uid});
  final String uid;

  @override
  Widget build(
    BuildContext context,
  ) => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: FirebaseFirestore.instance
        .collection('slots')
        .where('shopId', isEqualTo: uid)
        .where('status', isEqualTo: 'collected')
        .snapshots(),
    builder: (context, slotSnapshot) {
      if (slotSnapshot.hasError) {
        return const _Info(
          'Could not load dashboard totals. Check your connection.',
        );
      }
      if (!slotSnapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('bags')
            .where('shopId', isEqualTo: uid)
            .snapshots(),
        builder: (context, bagSnapshot) {
          if (bagSnapshot.hasError) {
            return const _Info(
              'Could not load offer prices for dashboard. Check your connection.',
            );
          }
          if (!bagSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final bagsById = <String, Map<String, dynamic>>{
            for (final doc in bagSnapshot.data!.docs) doc.id: doc.data(),
          };
          final collectedDocs = slotSnapshot.data!.docs.toList()
            ..sort((a, b) {
              final timeA = a.data()['collectedAt'] as Timestamp?;
              final timeB = b.data()['collectedAt'] as Timestamp?;
              if (timeA == null && timeB == null) return 0;
              if (timeA == null) return 1;
              if (timeB == null) return -1;
              return timeB.compareTo(timeA);
            });
          final summary = ShopDashboardSummary.fromRecords(
            slots: collectedDocs.map((doc) => doc.data()),
            bagsById: bagsById,
          );

          if (summary.totalCollected == 0) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'No collected bags yet. Scan a customer or charity QR code at pickup to record totals.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const _PickupScanner(),
                        ),
                      ),
                      icon: const Icon(Icons.qr_code_scanner),
                      label: const Text('Scan QR'),
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _DashboardMetricCard(
                label: 'Collected sales',
                value: '${summary.collectedSales}',
                detail: 'Confirmed paid customer pickups',
              ),
              const SizedBox(height: 12),
              _DashboardMetricCard(
                label: 'Collected donations',
                value: '${summary.collectedDonations}',
                detail: 'Confirmed free charity pickups',
              ),
              const SizedBox(height: 12),
              _DashboardMetricCard(
                label: 'Estimated cash income',
                value: 'Rs ${summary.estimatedIncomePkr}',
                detail: 'Based on offer prices of collected paid bags (cash paid at counter)',
              ),
              const SizedBox(height: 12),
              _DashboardMetricCard(
                label: 'Total bags rescued',
                value: '${summary.totalCollected}',
                detail:
                    'Original food value Rs ${summary.originalValueSavedPkr}',
              ),
              const SizedBox(height: 20),
              Text(
                'Recent pickups',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              for (final slotDoc in collectedDocs.take(10))
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _CollectedSlotTile(
                    slot: slotDoc.data(),
                    bag: bagsById[slotDoc.data()['bagId'] as String? ?? ''],
                  ),
                ),
            ],
          );
        },
      );
    },
  );
}

class _DashboardMetricCard extends StatelessWidget {
  const _DashboardMetricCard({
    required this.label,
    required this.value,
    required this.detail,
  });

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            value,
            style: Theme.of(context).textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(detail, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    ),
  );
}

class _CollectedSlotTile extends StatelessWidget {
  const _CollectedSlotTile({required this.slot, required this.bag});

  final Map<String, dynamic> slot;
  final Map<String, dynamic>? bag;

  @override
  Widget build(BuildContext context) {
    final category = bag?['category'] as String? ?? 'food';
    final mode = slot['mode'] as String? ?? 'paid';
    final price = (bag?['pricePkr'] as num?)?.toInt() ?? 0;
    final collectedAt = (slot['collectedAt'] as Timestamp?)?.toDate().toLocal();
    final timeLabel = collectedAt == null
        ? 'Confirmed'
        : '${collectedAt.year}-${collectedAt.month.toString().padLeft(2, '0')}-${collectedAt.day.toString().padLeft(2, '0')} '
              '${TimeOfDay.fromDateTime(collectedAt).format(context)}';
    return Card(
      child: ListTile(
        title: Text('$category bag'),
        subtitle: Text(timeLabel),
        trailing: Text(
          mode == 'free' ? 'Donation' : 'Rs $price',
          style: Theme.of(context).textTheme.titleSmall,
        ),
      ),
    );
  }
}

class _ShopProfile extends ConsumerStatefulWidget {
  const _ShopProfile({this.existing});
  final Map<String, dynamic>? existing;
  @override
  ConsumerState<_ShopProfile> createState() => _ShopProfileState();
}

class _ShopProfileState extends ConsumerState<_ShopProfile> {
  late final name = TextEditingController(
    text: widget.existing?['name'] as String? ?? '',
  );
  late final address = TextEditingController(
    text: widget.existing?['address'] as String? ?? '',
  );
  late final city = TextEditingController(
    text: widget.existing?['city'] as String? ?? '',
  );
  late final hours = TextEditingController(
    text: widget.existing?['openingHours'] as String? ?? '',
  );
  late final lat = TextEditingController(
    text: widget.existing?['lat']?.toString() ?? '',
  );
  late final lng = TextEditingController(
    text: widget.existing?['lng']?.toString() ?? '',
  );
  bool busy = false;
  bool locating = false;
  String? error;

  @override
  void dispose() {
    for (final controller in [name, address, city, hours, lat, lng]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> useCurrentLocation() async {
    setState(() {
      locating = true;
      error = null;
    });
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          setState(
            () => error = 'Location services are disabled. Enter latitude and longitude manually.',
          );
        }
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        if (mounted) {
          setState(
            () => error = 'Location permission denied. Enter latitude and longitude manually.',
          );
        }
        return;
      }

      final position = await Geolocator.getCurrentPosition();
      if (!mounted) return;
      lat.text = position.latitude.toStringAsFixed(6);
      lng.text = position.longitude.toStringAsFixed(6);
      try {
        final places = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (city.text.trim().isEmpty && places.isNotEmpty) {
          city.text = places.first.locality ?? '';
        }
      } catch (_) {}
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not get current location. Enter latitude and longitude manually.',
        );
      }
    } finally {
      if (mounted) setState(() => locating = false);
    }
  }

  Future<void> save() async {
    final latitude = double.tryParse(lat.text.trim());
    final longitude = double.tryParse(lng.text.trim());
    if (latitude == null || longitude == null) {
      setState(() => error = 'Enter your shop latitude and longitude.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(shopServiceProvider)
          .saveProfile(
            name: name.text,
            address: address.text,
            openingHours: hours.text,
            city: city.text,
            lat: latitude,
            lng: longitude,
          );
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pickPin() async {
    final latitude = double.tryParse(lat.text);
    final longitude = double.tryParse(lng.text);
    final chosen = await Navigator.of(context).push<LatLng>(
      MaterialPageRoute(
        builder: (_) => ShopPinPicker(
          initial: latitude == null || longitude == null
              ? null
              : LatLng(latitude, longitude),
        ),
      ),
    );
    if (chosen != null) {
      lat.text = chosen.latitude.toStringAsFixed(6);
      lng.text = chosen.longitude.toStringAsFixed(6);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Shop profile')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Enter your shop details before posting bags.'),
          const SizedBox(height: 16),
          TextField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Shop name'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: address,
            decoration: const InputDecoration(labelText: 'Address'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: city,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'City',
              helperText: 'Customers in this city can find your offers',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: hours,
            decoration: const InputDecoration(labelText: 'Opening hours'),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: busy || locating ? null : useCurrentLocation,
            icon: const Icon(Icons.my_location),
            label: Text(
              locating ? 'Getting location…' : 'Use current location',
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: busy ? null : pickPin,
            icon: const Icon(Icons.place_outlined),
            label: const Text('Choose location on map'),
          ),
          if (double.tryParse(lat.text) != null &&
              double.tryParse(lng.text) != null)
            TextButton(
              onPressed: () async {
                final opened = await openMap(
                  shopMapUri(double.parse(lat.text), double.parse(lng.text)),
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
              child: const Text('View in Google Maps'),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: lat,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: const InputDecoration(
              labelText: 'Latitude',
              helperText: 'For nearby sorting later',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: lng,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: const InputDecoration(labelText: 'Longitude'),
          ),
          if (error != null) _ErrorText(error!),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : save,
            child: Text(busy ? 'Saving…' : 'Save shop'),
          ),
        ],
      ),
    ),
  );
}

class _NewOffer extends ConsumerStatefulWidget {
  const _NewOffer();
  @override
  ConsumerState<_NewOffer> createState() => _NewOfferState();
}

class _NewOfferState extends ConsumerState<_NewOffer> {
  final categoryController = TextEditingController();
  final detailsController = TextEditingController();
  final original = TextEditingController();
  final price = TextEditingController();
  final quantity = TextEditingController();
  DateTime start = DateTime.now().add(const Duration(hours: 1));
  DateTime end = DateTime.now().add(const Duration(hours: 2));
  bool busy = false;
  bool locating = false;
  String? error;
  Uint8List? photoBytes;
  bool preparingPhoto = false;

  Future<void> choosePhoto(ImageSource source) async {
    setState(() {
      preparingPhoto = true;
      error = null;
    });
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        requestFullMetadata: false,
      );
      if (picked == null) return;
      Uint8List? compressed;
      for (final width in [1024, 800, 640]) {
        for (final quality in [68, 50, 35]) {
          compressed = await FlutterImageCompress.compressWithFile(
            picked.path,
            minWidth: width,
            minHeight: width,
            quality: quality,
            format: CompressFormat.jpeg,
            keepExif: false,
          );
          if (compressed != null &&
              compressed.isNotEmpty &&
              compressed.length <= 160 * 1024) {
            break;
          }
        }
        if (compressed != null &&
            compressed.isNotEmpty &&
            compressed.length <= 160 * 1024) {
          break;
        }
      }
      if (compressed == null ||
          compressed.isEmpty ||
          compressed.length > 160 * 1024) {
        throw Exception(
          'Photo is too large after compression. Choose another photo.',
        );
      }
      if (mounted) {
        setState(() {
          photoBytes = compressed;
          error = null;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => error = 'Could not prepare the photo. Choose a smaller image and try again.',
        );
      }
    } finally {
      if (mounted) setState(() => preparingPhoto = false);
    }
  }

  @override
  void dispose() {
    categoryController.dispose();
    detailsController.dispose();
    original.dispose();
    price.dispose();
    quantity.dispose();
    super.dispose();
  }

  Future<void> pickTime(bool isStart) async {
    final current = isStart ? start : end;
    final date = await showDatePicker(
      context: context,
      initialDate: current,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(current),
    );
    if (time == null || !mounted) return;
    final chosen = DateTime(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    setState(() {
      if (isStart) {
        start = chosen;
      } else {
        end = chosen;
      }
    });
  }

  Future<void> post() async {
    final oldPrice = int.tryParse(original.text.trim());
    final newPrice = int.tryParse(price.text.trim());
    final count = int.tryParse(quantity.text.trim());
    if (oldPrice == null || newPrice == null || count == null) {
      setState(() => error = 'Enter whole numbers for prices and quantity.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref
          .read(offerServiceProvider)
          .create(
            OfferDraft(
              category: categoryController.text.trim(),
              details: detailsController.text.trim(),
              originalPricePkr: oldPrice,
              pricePkr: newPrice,
              quantity: count,
              pickupStart: start,
              pickupEnd: end,
              photoBytes: photoBytes,
            ),
          );
      if (mounted) Navigator.of(context).pop();
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Post bags')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text('Post today’s extra food so someone nearby can enjoy it.'),
          const SizedBox(height: 14),
          if (photoBytes != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.memory(
                photoBytes!,
                height: 170,
                width: double.infinity,
                fit: BoxFit.cover,
              ),
            ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: busy || preparingPhoto
                    ? null
                    : () => choosePhoto(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Take bag photo'),
              ),
              OutlinedButton.icon(
                onPressed: busy || preparingPhoto
                    ? null
                    : () => choosePhoto(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: Text(
                  photoBytes == null ? 'Choose bag photo' : 'Replace photo',
                ),
              ),
            ],
          ),
          if (preparingPhoto) const LinearProgressIndicator(),
          const SizedBox(height: 12),
          TextField(
            controller: categoryController,
            textCapitalization: TextCapitalization.words,
            maxLength: 40,
            decoration: const InputDecoration(
              labelText: 'Food category',
              hintText: 'e.g. Bakery, Meals, Sweets, Fast Food',
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: detailsController,
            textCapitalization: TextCapitalization.sentences,
            maxLines: 3,
            maxLength: 300,
            decoration: const InputDecoration(
              labelText: 'What is included in the bag?',
              hintText: 'e.g. 2 croissants, 1 bread loaf, 3 brownies',
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: original,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Original value (Rs)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: price,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Cash price (Rs)'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: quantity,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Number of bags (1–50)',
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: () => pickTime(true),
            child: Text('Pickup starts: ${start.toLocal()}'.split('.').first),
          ),
          OutlinedButton(
            onPressed: () => pickTime(false),
            child: Text('Pickup ends: ${end.toLocal()}'.split('.').first),
          ),
          if (error != null) _ErrorText(error!),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: busy ? null : post,
            child: Text(busy ? 'Posting…' : 'Post offer'),
          ),
        ],
      ),
    ),
  );
}

class _ShopOffers extends StatelessWidget {
  const _ShopOffers({required this.uid});
  final String uid;

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: FirebaseFirestore.instance
        .collection('bags')
        .where('shopId', isEqualTo: uid)
        .snapshots(),
    builder: (context, bags) {
      if (bags.hasError) {
        return const _Info('Could not load offers. Check your connection.');
      }
      if (!bags.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      if (bags.data!.docs.isEmpty) {
        return const _Info('No offers yet. Tap Post bags to start.');
      }
      return StreamBuilder(
        stream: FirebaseFirestore.instance
            .collection('slots')
            .where('shopId', isEqualTo: uid)
            .snapshots(),
        builder: (context, slots) {
          if (slots.hasError) {
            return const _Info('Could not load live bag counts.');
          }
          if (!slots.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final allSlots = slots.data!.docs;
          final allBags = bags.data!.docs.toList()
            ..sort((a, b) {
              final x = a.data()['pickupEnd'] as Timestamp;
              final y = b.data()['pickupEnd'] as Timestamp;
              return y.compareTo(x);
            });
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: allBags.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final bag = allBags[index];
              final related = allSlots
                  .where((slot) => slot.data()['bagId'] == bag.id)
                  .toList();
              return _OfferCard(bag: bag, slots: related);
            },
          );
        },
      );
    },
  );
}

class _OfferCard extends ConsumerStatefulWidget {
  const _OfferCard({required this.bag, required this.slots});
  final QueryDocumentSnapshot<Map<String, dynamic>> bag;
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> slots;
  @override
  ConsumerState<_OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends ConsumerState<_OfferCard> {
  bool busy = false;
  bool locating = false;
  String? error;

  Future<void> closeOffer() async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(offerServiceProvider).close(widget.bag.id);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> donate(int available) async {
    int? amount;
    try {
      amount = await showDialog<int>(
        context: context,
        builder: (_) => _DonateDialog(available: available),
      );
    } catch (_) {
      amount = null;
    }
    if (amount == null) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ref.read(donationServiceProvider).convert(widget.bag.id, amount);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = widget.bag.data();
    final paid = widget.slots
        .where(
          (s) =>
              s.data()['mode'] == 'paid' && s.data()['status'] == 'available',
        )
        .length;
    final free = widget.slots
        .where(
          (s) =>
              s.data()['mode'] == 'free' && s.data()['status'] == 'available',
        )
        .length;
    final reservedPaid = widget.slots
        .where(
          (s) => s.data()['mode'] == 'paid' && s.data()['status'] == 'reserved',
        )
        .length;
    final reservedFree = widget.slots
        .where(
          (s) => s.data()['mode'] == 'free' && s.data()['status'] == 'reserved',
        )
        .length;
    final collected = widget.slots
        .where((s) => s.data()['status'] == 'collected')
        .length;
    final pickupStart = (data['pickupStart'] as Timestamp?)?.toDate();
    final pickupEnd = (data['pickupEnd'] as Timestamp?)?.toDate();
    final closed = data['closed'] == true;
    final expired = pickupEnd != null && !pickupEnd.isAfter(DateTime.now());
    final canDonate = !busy && paid > 0 && !closed && !expired;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            BagImage(
              bagId: widget.bag.id,
              category: data['category'] as String,
            ),
            const SizedBox(height: 12),
            Text(
              '${data['category']} bag',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            if ((data['details'] as String? ?? '').trim().isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                (data['details'] as String).trim(),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              'Rs ${data['pricePkr']} · $paid for sale · $free free · '
              '${reservedPaid + reservedFree} reserved · $collected collected',
            ),
            if (pickupStart != null && pickupEnd != null)
              Text(
                'Pick up ${TimeOfDay.fromDateTime(pickupStart).format(context)}–'
                '${TimeOfDay.fromDateTime(pickupEnd).format(context)}',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            Text(
              closed
                  ? 'Closed'
                  : expired
                  ? 'Pickup window ended'
                  : 'Open',
            ),
            if (error != null) _ErrorText(error!),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton(
                  onPressed: canDonate ? () => donate(paid) : null,
                  child: Text(busy ? 'Working…' : 'Donate available bags'),
                ),
                if (!closed)
                  TextButton(
                    onPressed: busy ? null : closeOffer,
                    child: const Text('Close offer'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DonateDialog extends StatefulWidget {
  const _DonateDialog({required this.available});
  final int available;

  @override
  State<_DonateDialog> createState() => _DonateDialogState();
}

class _DonateDialogState extends State<_DonateDialog> {
  final controller = TextEditingController(text: '1');

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Donate bags'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('${widget.available} unreserved paid bags available.'),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'How many?'),
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () =>
            Navigator.pop(context, int.tryParse(controller.text.trim())),
        child: const Text('Convert to free'),
      ),
    ],
  );
}

class _PickupScanner extends ConsumerStatefulWidget {
  const _PickupScanner();
  @override
  ConsumerState<_PickupScanner> createState() => _PickupScannerState();
}

class _PickupScannerState extends ConsumerState<_PickupScanner> {
  final code = TextEditingController();
  bool busy = false;
  String? result;
  bool camera = false;

  @override
  void dispose() {
    code.dispose();
    super.dispose();
  }

  Future<void> confirm(String value) async {
    if (busy) return;
    setState(() {
      busy = true;
      result = null;
      camera = false;
    });
    try {
      await ref.read(pickupServiceProvider).confirm(value.trim());
      if (mounted) {
        setState(
          () => result = 'Pickup confirmed. This code cannot be used again.',
        );
      }
    } catch (e) {
      if (mounted) setState(() => result = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Confirm pickup')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'Scan the customer or charity QR code at the shop counter.',
          ),
          const SizedBox(height: 16),
          if (camera)
            SizedBox(
              height: 280,
              child: MobileScanner(
                onDetect: (capture) {
                  final value = capture.barcodes.firstOrNull?.rawValue;
                  if (value != null) confirm(value);
                },
              ),
            ),
          OutlinedButton(
            onPressed: () => setState(() => camera = !camera),
            child: Text(camera ? 'Close camera' : 'Open camera scanner'),
          ),
          const SizedBox(height: 20),
          const Text('For emulator demos, paste the QR value instead.'),
          TextField(
            controller: code,
            decoration: const InputDecoration(labelText: 'Pickup code'),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: busy ? null : () => confirm(code.text),
            child: Text(busy ? 'Checking…' : 'Confirm code'),
          ),
          if (result != null)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: Text(result!),
            ),
        ],
      ),
    ),
  );
}

class _Info extends StatelessWidget {
  const _Info(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}

class _ErrorText extends StatelessWidget {
  const _ErrorText(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 12),
    child: Text(
      text,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}
