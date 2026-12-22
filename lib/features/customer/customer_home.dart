import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/bag_image.dart';
import '../../core/map_links.dart';
import '../claims/claim_service.dart';
import 'live_directions_map.dart';

class CustomerHome extends StatelessWidget {
  const CustomerHome({super.key, this.charity = false});
  final bool charity;

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: Column(
      children: [
        const TabBar(
          tabs: [
            Tab(text: 'Available'),
            Tab(text: 'My pickups'),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              _AvailableBags(charity: charity),
              _MyPickups(charity: charity),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Bag {
  const _Bag({
    required this.id,
    required this.shopId,
    required this.category,
    required this.details,
    required this.originalPrice,
    required this.price,
    required this.pickupStart,
    required this.pickupEnd,
  });

  final String id;
  final String shopId;
  final String category;
  final String details;
  final int originalPrice;
  final int price;
  final DateTime pickupStart;
  final DateTime pickupEnd;

  static _Bag fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return _Bag(
      id: doc.id,
      shopId: data['shopId'] as String,
      category: data['category'] as String,
      details: (data['details'] as String? ?? '').trim(),
      originalPrice: data['originalPricePkr'] as int,
      price: data['pricePkr'] as int,
      pickupStart: (data['pickupStart'] as Timestamp).toDate(),
      pickupEnd: (data['pickupEnd'] as Timestamp).toDate(),
    );
  }
}

String _time(BuildContext context, DateTime value) =>
    TimeOfDay.fromDateTime(value).format(context);

Stream<QuerySnapshot<Map<String, dynamic>>> _availableSlots(
  String bagId,
  String mode,
) => FirebaseFirestore.instance
    .collection('slots')
    .where('bagId', isEqualTo: bagId)
    .where('mode', isEqualTo: mode)
    .where('status', isEqualTo: 'available')
    .snapshots();

Stream<QuerySnapshot<Map<String, dynamic>>> _allAvailableSlots() =>
    FirebaseFirestore.instance
        .collection('slots')
        .where('status', isEqualTo: 'available')
        .snapshots();

Map<String, int> availableSlotCountsByBag(
  Iterable<Map<String, dynamic>> slots, {
  required String mode,
}) {
  final counts = <String, int>{};
  for (final slot in slots) {
    if (slot['status'] != 'available' || slot['mode'] != mode) continue;
    final bagId = slot['bagId'];
    if (bagId is String && bagId.isNotEmpty) {
      counts[bagId] = (counts[bagId] ?? 0) + 1;
    }
  }
  return counts;
}

class _ShopInfo {
  const _ShopInfo({
    required this.name,
    required this.city,
    this.lat,
    this.lng,
    this.disabled = false,
  });

  final String name;
  final String city;
  final double? lat;
  final double? lng;
  final bool disabled;

  bool get hasCoordinates =>
      lat != null &&
      lng != null &&
      lat!.isFinite &&
      lng!.isFinite &&
      lat! >= -90 &&
      lat! <= 90 &&
      lng! >= -180 &&
      lng! <= 180;

  static _ShopInfo fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    return _ShopInfo(
      name: data['name'] as String? ?? 'Local shop',
      city: data['city'] as String? ?? '',
      lat: (data['lat'] as num?)?.toDouble(),
      lng: (data['lng'] as num?)?.toDouble(),
      disabled: data['disabled'] == true,
    );
  }
}

class _AvailableBags extends StatefulWidget {
  const _AvailableBags({required this.charity});
  final bool charity;

  @override
  State<_AvailableBags> createState() => _AvailableBagsState();
}

class _AvailableBagsState extends State<_AvailableBags> {
  static const _priceLimits = [250, 400, 600];
  static const _distanceLimitsKm = [2.0, 5.0, 10.0];

  String? _selectedCategory;
  int? _maxPricePkr;
  double? _maxDistanceKm;
  bool _favouritesOnly = false;
  bool _favouriteBusy = false;

  Position? _position;
  StreamSubscription<Position>? _positionSub;
  bool _locationLoading = false;
  String? _locationNotice;

  @override
  void initState() {
    super.initState();
    _loadLocation();
  }

  @override
  void dispose() {
    _positionSub?.cancel();
    super.dispose();
  }

  Future<void> _loadLocation() async {
    if (_locationLoading) return;
    setState(() {
      _locationLoading = true;
      _locationNotice = null;
    });
    try {
      final enabled = await Geolocator.isLocationServiceEnabled();
      if (!enabled) {
        if (mounted) {
          setState(() {
            _position = null;
            _maxDistanceKm = null;
            _locationNotice = 'Location is off. Showing all offers.';
          });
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
          setState(() {
            _position = null;
            _maxDistanceKm = null;
            _locationNotice = 'Location permission denied. Showing all offers.';
          });
        }
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.low,
          timeLimit: Duration(seconds: 8),
        ),
      );
      if (mounted) {
        setState(() {
          _position = position;
          _locationNotice = null;
        });
      }
      await _positionSub?.cancel();
      if (!mounted) return;
      _positionSub = Geolocator.getPositionStream(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          distanceFilter: 25,
        ),
      ).listen(
        (next) {
          if (mounted) {
            setState(() {
              _position = next;
              _locationNotice = null;
            });
          }
        },
        onError: (_) {},
      );
    } catch (_) {
      if (mounted) {
        setState(() {
          _position = null;
          _maxDistanceKm = null;
          _locationNotice = 'Location unavailable. Showing all offers.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _locationLoading = false);
      }
    }
  }

  double? _distanceKmFor(_ShopInfo? shop) {
    final pos = _position;
    if (pos == null || shop == null || !shop.hasCoordinates) {
      return null;
    }
    return Geolocator.distanceBetween(
          pos.latitude,
          pos.longitude,
          shop.lat!,
          shop.lng!,
        ) /
        1000.0;
  }

  bool get _hasActiveFilters =>
      _selectedCategory != null ||
      _maxPricePkr != null ||
      _maxDistanceKm != null ||
      _favouritesOnly;

  void _clearFilters() {
    setState(() {
      _selectedCategory = null;
      _maxPricePkr = null;
      _maxDistanceKm = null;
      _favouritesOnly = false;
    });
  }

  Future<void> _toggleFavourite(
    String shopId,
    bool isFavourite,
    int currentCount,
  ) async {
    if (_favouriteBusy) return;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Sign in again to update favourites.')),
        );
      }
      return;
    }
    if (!isFavourite && currentCount >= 100) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You can save up to 100 favourite shops. Remove one first.',
            ),
          ),
        );
      }
      return;
    }
    setState(() => _favouriteBusy = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(uid).update({
        'favouriteShopIds': isFavourite
            ? FieldValue.arrayRemove([shopId])
            : FieldValue.arrayUnion([shopId]),
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not update favourites. Check your connection and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _favouriteBusy = false);
    }
  }

  void _openBagDetail(_Bag bag) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _BagDetail(bag: bag, charity: widget.charity),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final mode = widget.charity ? 'free' : 'paid';
    final userStream = uid == null
        ? const Stream<DocumentSnapshot<Map<String, dynamic>>?>.empty()
        : FirebaseFirestore.instance.collection('users').doc(uid).snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('bags')
          .where('closed', isEqualTo: false)
          .snapshots(),
      builder: (context, bagSnapshot) {
        if (bagSnapshot.hasError) {
          return const _Message(
            'Could not load offers. Check your connection and reopen this screen.',
          );
        }
        if (!bagSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _allAvailableSlots(),
          builder: (context, slotSnapshot) {
            if (slotSnapshot.hasError) {
              return const _Message(
                'Could not load bag availability. Check your connection and try again.',
              );
            }
            if (!slotSnapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final slotCounts = availableSlotCountsByBag(
              slotSnapshot.data!.docs.map((doc) => doc.data()),
              mode: mode,
            );
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('shops')
                  .snapshots(),
              builder: (context, shopSnapshot) {
                if (shopSnapshot.hasError) {
                  return const _Message(
                    'Could not load shop details. Check your connection and try again.',
                  );
                }
                if (!shopSnapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final shops = <String, _ShopInfo>{
                  for (final doc in shopSnapshot.data?.docs ?? const [])
                    doc.id: _ShopInfo.fromDoc(doc),
                };
                return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>?>(
                  stream: userStream,
                  builder: (context, userSnapshot) {
                    if (userSnapshot.hasError) {
                      return const _Message(
                        'Could not load your profile. Check your connection and try again.',
                      );
                    }
                    if (uid != null && !userSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final rawFavs =
                        userSnapshot.data?.data()?['favouriteShopIds']
                            as List<dynamic>? ??
                        const [];
                    final favouriteShopIds = rawFavs
                        .whereType<String>()
                        .toSet();
                    final customerCity =
                        (userSnapshot.data?.data()?['city'] as String?) ?? '';

                    final now = DateTime.now();
                    final allAvailableBags = bagSnapshot.data!.docs
                        .map(_Bag.fromDoc)
                        .where(
                          (bag) =>
                              bag.pickupEnd.isAfter(now) &&
                              (slotCounts[bag.id] ?? 0) > 0,
                        )
                        .toList();

                    final categoryMap = <String, String>{};
                    for (final bag in allAvailableBags) {
                      final key = bag.category.trim().toLowerCase();
                      if (key.isNotEmpty) {
                        categoryMap.putIfAbsent(key, () => bag.category.trim());
                      }
                    }
                    final dynamicCategories = categoryMap.values.toList()
                      ..sort(
                        (a, b) => a.toLowerCase().compareTo(b.toLowerCase()),
                      );

                    final filteredBags = allAvailableBags.where((bag) {
                      if (shops[bag.shopId]?.disabled == true) {
                        return false;
                      }
                      if (!widget.charity &&
                          !sameCity(
                            customerCity,
                            shops[bag.shopId]?.city ?? '',
                          )) {
                        return false;
                      }
                      if (_selectedCategory != null &&
                          bag.category.trim().toLowerCase() !=
                              _selectedCategory!.trim().toLowerCase()) {
                        return false;
                      }
                      if (!widget.charity &&
                          _maxPricePkr != null &&
                          bag.price > _maxPricePkr!) {
                        return false;
                      }
                      if (_favouritesOnly &&
                          !favouriteShopIds.contains(bag.shopId)) {
                        return false;
                      }
                      if (_maxDistanceKm != null) {
                        final dist = _distanceKmFor(shops[bag.shopId]);
                        if (dist == null || dist > _maxDistanceKm!) {
                          return false;
                        }
                      }
                      return true;
                    }).toList();

                    filteredBags.sort((a, b) {
                      if (_position != null) {
                        final distA = _distanceKmFor(shops[a.shopId]);
                        final distB = _distanceKmFor(shops[b.shopId]);
                        if (distA != null && distB != null) {
                          final cmp = distA.compareTo(distB);
                          if (cmp != 0) return cmp;
                        } else if (distA != null) {
                          return -1;
                        } else if (distB != null) {
                          return 1;
                        }
                      }
                      return a.pickupEnd.compareTo(b.pickupEnd);
                    });

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              widget.charity
                                  ? 'Free bags ready for collection'
                                  : 'Good food in $customerCity',
                              style: Theme.of(context).textTheme.headlineMedium,
                            ),
                          ),
                        ),
                        _FilterBar(
                          charity: widget.charity,
                          categories: dynamicCategories,
                          selectedCategory: _selectedCategory,
                          onCategoryChanged: (value) =>
                              setState(() => _selectedCategory = value),
                          priceLimits: _priceLimits,
                          maxPricePkr: _maxPricePkr,
                          onMaxPriceChanged: (value) =>
                              setState(() => _maxPricePkr = value),
                          distanceLimitsKm: _distanceLimitsKm,
                          maxDistanceKm: _maxDistanceKm,
                          locationAvailable: _position != null,
                          onMaxDistanceChanged: (value) =>
                              setState(() => _maxDistanceKm = value),
                          favouritesOnly: _favouritesOnly,
                          onFavouritesChanged: (value) =>
                              setState(() => _favouritesOnly = value),
                          locationNotice: _locationNotice,
                          locationLoading: _locationLoading,
                          onRetryLocation: _loadLocation,
                        ),
                        Expanded(
                          child: allAvailableBags.isEmpty
                              ? _Message(
                                  widget.charity
                                      ? 'No free donation bags are available right now. Check again later.'
                                      : 'No bags are available right now. Check again later.',
                                )
                              : filteredBags.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          widget.charity
                                              ? 'No donations match your filters.'
                                              : 'No bags in $customerCity match your filters. Try again later or clear filters.',
                                          textAlign: TextAlign.center,
                                        ),
                                        if (_hasActiveFilters) ...[
                                          const SizedBox(height: 12),
                                          OutlinedButton(
                                            onPressed: _clearFilters,
                                            child: const Text('Clear filters'),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.all(16),
                                  itemCount: filteredBags.length,
                                  separatorBuilder: (_, _) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) {
                                    final bag = filteredBags[index];
                                    final shop = shops[bag.shopId];
                                    final isFav = favouriteShopIds.contains(
                                      bag.shopId,
                                    );
                                    return _BagCard(
                                      bag: bag,
                                      availableCount: slotCounts[bag.id] ?? 0,
                                      charity: widget.charity,
                                      shopName: shop?.name ?? 'Local shop',
                                      distanceKm: _distanceKmFor(shop),
                                      isFavourite: isFav,
                                      onToggleFavourite:
                                          uid == null || _favouriteBusy
                                          ? null
                                          : () => _toggleFavourite(
                                              bag.shopId,
                                              isFav,
                                              favouriteShopIds.length,
                                            ),
                                      onViewBag: () => _openBagDetail(bag),
                                    );
                                  },
                                ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.charity,
    required this.categories,
    required this.selectedCategory,
    required this.onCategoryChanged,
    required this.priceLimits,
    required this.maxPricePkr,
    required this.onMaxPriceChanged,
    required this.distanceLimitsKm,
    required this.maxDistanceKm,
    required this.locationAvailable,
    required this.onMaxDistanceChanged,
    required this.favouritesOnly,
    required this.onFavouritesChanged,
    required this.locationNotice,
    required this.locationLoading,
    required this.onRetryLocation,
  });

  final bool charity;
  final List<String> categories;
  final String? selectedCategory;
  final ValueChanged<String?> onCategoryChanged;
  final List<int> priceLimits;
  final int? maxPricePkr;
  final ValueChanged<int?> onMaxPriceChanged;
  final List<double> distanceLimitsKm;
  final double? maxDistanceKm;
  final bool locationAvailable;
  final ValueChanged<double?> onMaxDistanceChanged;
  final bool favouritesOnly;
  final ValueChanged<bool> onFavouritesChanged;
  final String? locationNotice;
  final bool locationLoading;
  final VoidCallback onRetryLocation;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (locationNotice != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      locationNotice!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: locationLoading ? null : onRetryLocation,
                    child: Text(locationLoading ? 'Checking…' : 'Retry'),
                  ),
                ],
              ),
            ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                FilterChip(
                  label: const Text('Favourites'),
                  selected: favouritesOnly,
                  onSelected: onFavouritesChanged,
                ),
                const SizedBox(width: 8),
                for (final category in categories) ...[
                  ChoiceChip(
                    label: Text(category),
                    selected: selectedCategory == category,
                    onSelected: (selected) =>
                        onCategoryChanged(selected ? category : null),
                  ),
                  const SizedBox(width: 8),
                ],
                if (!charity)
                  for (final limit in priceLimits) ...[
                    ChoiceChip(
                      label: Text('≤ Rs $limit'),
                      selected: maxPricePkr == limit,
                      onSelected: (selected) =>
                          onMaxPriceChanged(selected ? limit : null),
                    ),
                    const SizedBox(width: 8),
                  ],
                if (locationAvailable)
                  for (final km in distanceLimitsKm) ...[
                    ChoiceChip(
                      label: Text('≤ ${km.toStringAsFixed(0)} km'),
                      selected: maxDistanceKm == km,
                      onSelected: (selected) =>
                          onMaxDistanceChanged(selected ? km : null),
                    ),
                    const SizedBox(width: 8),
                  ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BagCard extends StatelessWidget {
  const _BagCard({
    required this.bag,
    required this.availableCount,
    required this.charity,
    required this.shopName,
    required this.distanceKm,
    required this.isFavourite,
    required this.onToggleFavourite,
    required this.onViewBag,
  });

  final _Bag bag;
  final int availableCount;
  final bool charity;
  final String shopName;
  final double? distanceKm;
  final bool isFavourite;
  final VoidCallback? onToggleFavourite;
  final VoidCallback onViewBag;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return TweenAnimationBuilder<double>(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 280),
      tween: Tween(begin: 0, end: 1),
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.translate(
          offset: Offset(0, (1 - progress) * 8),
          child: child,
        ),
      ),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BagImage(bagId: bag.id, category: bag.category),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      shopName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  if (distanceKm != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '${distanceKm!.toStringAsFixed(1)} km',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                  if (onToggleFavourite != null)
                    IconButton(
                      onPressed: onToggleFavourite,
                      tooltip: isFavourite
                          ? 'Remove from favourites'
                          : 'Save to favourites',
                      icon: Icon(
                        isFavourite ? Icons.favorite : Icons.favorite_border,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                '${bag.category} bag',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (bag.details.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  bag.details,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 8),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.secondaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      charity ? 'Free donation' : 'Rs ${bag.price}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSecondaryContainer,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      'Pick up ${_time(context, bag.pickupStart)}–${_time(context, bag.pickupEnd)}',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSecondaryContainer,
                      ),
                    ),
                    Text(
                      '$availableCount left',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context)
                            .colorScheme
                            .onSecondaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: onViewBag,
                child: const Text('View bag'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShopName extends StatelessWidget {
  const _ShopName({required this.shopId});
  final String shopId;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('shops')
            .doc(shopId)
            .snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data();
          final name = data?['name'] as String? ?? 'Local shop';
          final address = data?['address'] as String? ?? '';
          final hours = data?['openingHours'] as String? ?? '';
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: Theme.of(context).textTheme.titleMedium),
              if (address.isNotEmpty)
                Text(address, style: Theme.of(context).textTheme.bodyMedium),
              if (hours.isNotEmpty)
                Text(
                  'Hours: $hours',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              if (data?['lat'] is num && data?['lng'] is num)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => LiveDirectionsMap(
                              shopName: name,
                              shopAddress: address,
                              shopLocation: LatLng(
                                (data!['lat'] as num).toDouble(),
                                (data['lng'] as num).toDouble(),
                              ),
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.map_outlined),
                      label: const Text('Live map'),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        final success = await openMap(
                          shopDirectionsUri(
                            (data!['lat'] as num).toDouble(),
                            (data['lng'] as num).toDouble(),
                          ),
                        );
                        if (!success && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Could not open directions. Try again later.',
                              ),
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.directions_outlined),
                      label: const Text('Get directions'),
                    ),
                  ],
                ),
            ],
          );
        },
      );
}

class _BagDetail extends ConsumerStatefulWidget {
  const _BagDetail({required this.bag, required this.charity});
  final _Bag bag;
  final bool charity;

  @override
  ConsumerState<_BagDetail> createState() => _BagDetailState();
}

class _BagDetailState extends ConsumerState<_BagDetail> {
  bool busy = false;
  String? error;
  String? reminderNote;
  List<PickupCode> codes = const [];
  int _selectedQuantity = 1;

  Future<void> reserve(int quantity) async {
    final windowLabel =
        '${_time(context, widget.bag.pickupStart)}–${_time(context, widget.bag.pickupEnd)}';
    setState(() {
      busy = true;
      error = null;
      reminderNote = null;
    });
    try {
      final service = ref.read(claimServiceProvider);
      final results = widget.charity
          ? await service.claimDonations(widget.bag.id, quantity)
          : await service.reserveMultiple(widget.bag.id, quantity);
      if (mounted) setState(() => codes = results);

      var shopName = 'Local shop';
      try {
        final shopDoc = await FirebaseFirestore.instance
            .collection('shops')
            .doc(widget.bag.shopId)
            .get();
        shopName = shopDoc.data()?['name'] as String? ?? shopName;
      } catch (_) {
        // Use fallback shop name if cached/network read fails.
      }
      final categoryLabel = results.length > 1
          ? '${results.length}x ${widget.bag.category}'
          : widget.bag.category;
      final note = await ref
          .read(reminderServiceProvider)
          .schedulePickupReminder(
            slotId: results.first.slotId,
            shopName: shopName,
            category: categoryLabel,
            pickupStart: widget.bag.pickupStart,
            pickupEnd: widget.bag.pickupEnd,
            windowLabel: windowLabel,
          );
      if (mounted) setState(() => reminderNote = note);
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bag details')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          BagImage(
            bagId: widget.bag.id,
            category: widget.bag.category,
            height: 220,
          ),
          const SizedBox(height: 16),
          _ShopName(shopId: widget.bag.shopId),
          const SizedBox(height: 12),
          Text(
            '${widget.bag.category} bag',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          if (widget.bag.details.isNotEmpty) ...[
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outline,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "What's included",
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      widget.bag.details,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onPrimaryContainer,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          if (widget.charity) const Text('Free charity donation'),
          if (!widget.charity)
            Text(
              'Rs ${widget.bag.price} · Original value Rs ${widget.bag.originalPrice}',
            ),
          Text(
            'Pick up ${_time(context, widget.bag.pickupStart)}–${_time(context, widget.bag.pickupEnd)}',
          ),
          const SizedBox(height: 20),
          if (codes.isNotEmpty) ...[
            Text(
              codes.length == 1
                  ? 'Reserved. Show this QR code at the shop.'
                  : 'Reserved ${codes.length} bags. Show each QR code at the shop.',
            ),
            if (reminderNote != null) ...[
              const SizedBox(height: 8),
              Text(reminderNote!, style: Theme.of(context).textTheme.bodySmall),
            ],
            const SizedBox(height: 16),
            for (var i = 0; i < codes.length; i++) ...[
              if (i > 0) const SizedBox(height: 12),
              if (codes.length > 1)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(
                          'Bag ${i + 1} of ${codes.length}',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 10),
                        _PickupQr(code: codes[i]),
                      ],
                    ),
                  ),
                )
              else
                _PickupQr(code: codes[i]),
            ],
          ] else
            StreamBuilder(
              stream: _availableSlots(
                widget.bag.id,
                widget.charity ? 'free' : 'paid',
              ),
              builder: (context, slots) {
                if (slots.hasError) {
                  return const Text(
                    'Could not check availability. Check your connection.',
                  );
                }
                if (!slots.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final count = slots.data!.docs.length;
                final effectiveQty = clampClaimQuantity(
                  _selectedQuantity,
                  count,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      count == 0
                          ? 'Sold out'
                          : '$count bag${count == 1 ? '' : 's'} available',
                    ),
                    if (count > 0) ...[
                      const SizedBox(height: 12),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Quantity',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleSmall,
                                    ),
                                    Text(
                                      'Up to $count available',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton.outlined(
                                tooltip: 'Decrease quantity',
                                onPressed: busy || effectiveQty <= 1
                                    ? null
                                    : () => setState(
                                        () => _selectedQuantity =
                                            effectiveQty - 1,
                                      ),
                                icon: const Icon(Icons.remove),
                              ),
                              SizedBox(
                                width: 40,
                                child: Text(
                                  '$effectiveQty',
                                  textAlign: TextAlign.center,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ),
                              IconButton.outlined(
                                tooltip: 'Increase quantity',
                                onPressed: busy || effectiveQty >= count
                                    ? null
                                    : () => setState(
                                        () => _selectedQuantity =
                                            effectiveQty + 1,
                                      ),
                                icon: const Icon(Icons.add),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: busy || effectiveQty == 0
                          ? null
                          : () => reserve(effectiveQty),
                      child: Text(
                        busy
                            ? 'Claiming…'
                            : effectiveQty == 0
                            ? 'Sold out'
                            : widget.charity
                            ? (effectiveQty == 1
                                  ? 'Claim 1 donation'
                                  : 'Claim $effectiveQty donations')
                            : (effectiveQty == 1
                                  ? 'Reserve 1 bag · Rs ${widget.bag.price}'
                                  : 'Reserve $effectiveQty bags · Rs ${widget.bag.price * effectiveQty}'),
                      ),
                    ),
                    if (count == 0)
                      OutlinedButton(
                        onPressed: () async {
                          try {
                            final mode = widget.charity ? 'free' : 'paid';
                            await Future.wait([
                              FirebaseFirestore.instance
                                  .collection('bags')
                                  .doc(widget.bag.id)
                                  .get(const GetOptions(source: Source.server)),
                              FirebaseFirestore.instance
                                  .collection('slots')
                                  .where('bagId', isEqualTo: widget.bag.id)
                                  .where('mode', isEqualTo: mode)
                                  .where('status', isEqualTo: 'available')
                                  .get(const GetOptions(source: Source.server)),
                            ]);
                            if (context.mounted) setState(() => error = null);
                          } catch (e) {
                            if (context.mounted) {
                              setState(
                                () => error =
                                    'Could not refresh. Check your connection.',
                              );
                            }
                          }
                        },
                        child: const Text('Refresh availability'),
                      ),
                  ],
                );
              },
            ),
          if (error != null) ...[
            const SizedBox(height: 12),
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    ),
  );
}

class _MyPickups extends StatelessWidget {
  const _MyPickups({required this.charity});
  final bool charity;

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return const _Message('Sign in to see your pickups.');
    return StreamBuilder(
      stream: FirebaseFirestore.instance
          .collection('slots')
          .where('claimantUid', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const _Message(
            'Could not load pickups. Check your connection.',
          );
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final slots =
            snapshot.data!.docs
                .where(
                  (doc) => doc.data()['mode'] == (charity ? 'free' : 'paid'),
                )
                .toList()
              ..sort((a, b) {
                final statusA = a.data()['status'] == 'reserved' ? 0 : 1;
                final statusB = b.data()['status'] == 'reserved' ? 0 : 1;
                if (statusA != statusB) return statusA.compareTo(statusB);
                final timeA =
                    (a.data()['collectedAt'] ?? a.data()['claimedAt'])
                        as Timestamp?;
                final timeB =
                    (b.data()['collectedAt'] ?? b.data()['claimedAt'])
                        as Timestamp?;
                if (timeA == null && timeB == null) return 0;
                if (timeA == null) return 1;
                if (timeB == null) return -1;
                return timeB.compareTo(timeA);
              });
        if (slots.isEmpty) {
          return const _Message(
            'No pickups yet. Browse available bags to reserve one.',
          );
        }
        return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance.collection('bags').snapshots(),
          builder: (context, bagSnapshot) {
            final bagsById = <String, Map<String, dynamic>>{
              for (final doc in bagSnapshot.data?.docs ?? const [])
                doc.id: doc.data(),
            };
            return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('shops')
                  .snapshots(),
              builder: (context, shopSnapshot) {
                final shopsById = <String, String>{
                  for (final doc in shopSnapshot.data?.docs ?? const [])
                    doc.id: doc.data()['name'] as String? ?? 'Local shop',
                };
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: slots.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final slot = slots[index];
                    final data = slot.data();
                    final bagId = data['bagId'] as String? ?? '';
                    final shopId = data['shopId'] as String? ?? '';
                    final token = data['pickupToken'] as String?;
                    final bagData = bagsById[bagId];
                    final shopName = shopsById[shopId] ?? 'Local shop';
                    final category = bagData?['category'] as String? ?? 'food';
                    final price = (bagData?['pricePkr'] as num?)?.toInt();
                    final pickupStart = (bagData?['pickupStart'] as Timestamp?)
                        ?.toDate();
                    final pickupEnd = (bagData?['pickupEnd'] as Timestamp?)
                        ?.toDate();
                    final collected = data['status'] == 'collected';
                    final code =
                        token != null && token.isNotEmpty && bagId.isNotEmpty
                        ? PickupCode(
                            bagId: bagId,
                            slotId: slot.id,
                            token: token,
                          )
                        : null;
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            BagImage(
                              bagId: bagId,
                              category: category,
                              height: 110,
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    shopName,
                                    style: Theme.of(context)
                                        .textTheme
                                        .titleMedium,
                                  ),
                                ),
                                Text(
                                  collected ? 'Collected' : 'Ready for pickup',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium,
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              charity
                                  ? '$category bag · Free donation'
                                  : price != null
                                  ? '$category bag · Rs $price'
                                  : '$category bag',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (pickupStart != null && pickupEnd != null) ...[
                              const SizedBox(height: 4),
                              Text(
                                'Pick up ${_time(context, pickupStart)}–${_time(context, pickupEnd)}',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                            if (!collected) _DirectionsButton(shopId: shopId),
                            if (data['status'] == 'reserved' &&
                                code != null) ...[
                              const SizedBox(height: 12),
                              const Text('Show this QR code to the shop.'),
                              const SizedBox(height: 8),
                              Center(child: _PickupQr(code: code)),
                            ],
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }
}

class _DirectionsButton extends StatelessWidget {
  const _DirectionsButton({required this.shopId});
  final String shopId;

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('shops')
            .doc(shopId)
            .snapshots(),
        builder: (context, snapshot) {
          final data = snapshot.data?.data();
          if (data?['lat'] is! num || data?['lng'] is! num) {
            return const SizedBox.shrink();
          }
          final name = data?['name'] as String? ?? 'Local shop';
          final address = data?['address'] as String? ?? '';
          return Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              TextButton.icon(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => LiveDirectionsMap(
                        shopName: name,
                        shopAddress: address,
                        shopLocation: LatLng(
                          (data!['lat'] as num).toDouble(),
                          (data['lng'] as num).toDouble(),
                        ),
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.map_outlined),
                label: const Text('Live map'),
              ),
              TextButton.icon(
                onPressed: () async {
                  final opened = await openMap(
                    shopDirectionsUri(
                      (data!['lat'] as num).toDouble(),
                      (data['lng'] as num).toDouble(),
                    ),
                  );
                  if (!opened && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Could not open directions.'),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.directions_outlined),
                label: const Text('Get directions'),
              ),
            ],
          );
        },
      );
}

class _PickupQr extends StatelessWidget {
  const _PickupQr({required this.code});
  final PickupCode code;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      QrImageView(
        data: code.encode(),
        size: 180,
        backgroundColor: Colors.white,
      ),
      TextButton.icon(
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: code.encode()));
          if (context.mounted) {
            ScaffoldMessenger.of(
              context,
            ).showSnackBar(const SnackBar(content: Text('Pickup code copied')));
          }
        },
        icon: const Icon(Icons.copy),
        label: const Text('Copy code for shop'),
      ),
    ],
  );
}

class _Message extends StatelessWidget {
  const _Message(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(text, textAlign: TextAlign.center),
    ),
  );
}
