import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';

class AdminHome extends StatelessWidget {
  const AdminHome({super.key});

  @override
  Widget build(BuildContext context) => const DefaultTabController(
    length: 2,
    child: Column(
      children: [
        TabBar(
          tabs: [
            Tab(text: 'Charities'),
            Tab(text: 'Shops'),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [_AdminCharitiesTab(), _AdminShopsTab()],
          ),
        ),
      ],
    ),
  );
}

class _AdminCharitiesTab extends StatelessWidget {
  const _AdminCharitiesTab();

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'charity')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _AdminMessage(
              'Could not load charities. Check your connection and admin access.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const _AdminMessage('No charity accounts registered yet.');
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final name = data['displayName'] as String? ?? 'Charity account';
              final city = data['city'] as String? ?? '';
              final approved = data['charityApproved'] as bool? ?? false;
              final status =
                  data['charityReviewStatus'] as String? ??
                  (approved ? 'approved' : 'pending');
              final note = data['charityReviewNote'] as String? ?? '';

              return DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outline,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          _StatusChip(
                            label: approved
                                ? 'Approved'
                                : (status == 'rejected'
                                      ? 'Rejected'
                                      : 'Pending'),
                            color: approved
                                ? LastBiteColors.leaf
                                : (status == 'rejected'
                                      ? LastBiteColors.error
                                      : LastBiteColors.wheat),
                            textColor: approved || status == 'rejected'
                                ? Colors.white
                                : LastBiteColors.ink,
                          ),
                        ],
                      ),
                      if (city.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          city,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ],
                      const SizedBox(height: 6),
                      StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                        stream: FirebaseFirestore.instance
                            .collection('charityDocuments')
                            .doc(doc.id)
                            .snapshots(),
                        builder: (context, docSnap) {
                          if (docSnap.hasError) {
                            return Text(
                              'Document status unavailable',
                              style: Theme.of(context).textTheme.bodySmall,
                            );
                          }
                          final docData = docSnap.data?.data();
                          final hasDoc =
                              docData != null && docData['bytes'] is Blob;
                          final title =
                              docData?['documentTitle'] as String? ??
                              'Verification document';
                          return Text(
                            hasDoc
                                ? 'Document uploaded: $title'
                                : 'No document uploaded yet',
                            style: Theme.of(context).textTheme.bodySmall,
                          );
                        },
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => _CharityReviewScreen(
                              charityUid: doc.id,
                              displayName: name,
                              city: city,
                              approved: approved,
                              status: status,
                              note: note,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.fact_check_outlined),
                        label: const Text('Review'),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
}

class _CharityReviewScreen extends ConsumerStatefulWidget {
  const _CharityReviewScreen({
    required this.charityUid,
    required this.displayName,
    required this.city,
    required this.approved,
    required this.status,
    required this.note,
  });

  final String charityUid;
  final String displayName;
  final String city;
  final bool approved;
  final String status;
  final String note;

  @override
  ConsumerState<_CharityReviewScreen> createState() =>
      _CharityReviewScreenState();
}

class _CharityReviewScreenState extends ConsumerState<_CharityReviewScreen> {
  late final TextEditingController _noteController = TextEditingController(
    text: widget.note,
  );
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _decide(bool approve) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(adminServiceProvider)
          .reviewCharity(
            charityUid: widget.charityUid,
            approve: approve,
            note: _noteController.text,
          );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            approve ? 'Charity approved.' : 'Charity marked as rejected.',
          ),
        ),
      );
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _formatDate(BuildContext context, Timestamp? ts) {
    if (ts == null) return 'Unknown date';
    final d = ts.toDate().toLocal();
    final time = TimeOfDay.fromDateTime(d).format(context);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} $time';
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Review charity')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Text(
              widget.displayName,
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            if (widget.city.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(widget.city, style: Theme.of(context).textTheme.bodyMedium),
            ],
            const SizedBox(height: 6),
            Text(
              'Current status: ${widget.approved ? 'Approved' : widget.status}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: 20),
            Text(
              'Verification document',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 8),
            StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('charityDocuments')
                  .doc(widget.charityUid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Text(
                    'Could not load document. Check your connection and try again.',
                    style: TextStyle(color: colorScheme.error),
                  );
                }
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: CircularProgressIndicator()),
                  );
                }
                final data = snapshot.data?.data();
                final bytes = data?['bytes'];
                if (data == null || bytes is! Blob) {
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: colorScheme.outline),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Padding(
                      padding: EdgeInsets.all(16),
                      child: Text(
                        'This charity has not uploaded a verification document yet.',
                      ),
                    ),
                  );
                }
                final title =
                    data['documentTitle'] as String? ?? 'Verification document';
                final submittedAt = data['submittedAt'] as Timestamp?;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      'Uploaded ${_formatDate(context, submittedAt)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 10),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border.all(color: colorScheme.outline),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(9),
                        child: InteractiveViewer(
                          maxScale: 4,
                          child: Image.memory(
                            bytes.bytes,
                            width: double.infinity,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Padding(
                              padding: EdgeInsets.all(16),
                              child: Text('Could not render document image.'),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pinch to zoom into the document.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                );
              },
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _noteController,
              maxLines: 3,
              maxLength: 300,
              decoration: const InputDecoration(
                labelText: 'Review note (optional)',
                hintText: 'Add a reason if rejecting, or verification notes',
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!, style: TextStyle(color: colorScheme.error)),
            ],
            const SizedBox(height: 16),
            Wrap(
              spacing: 12,
              runSpacing: 8,
              children: [
                FilledButton.icon(
                  onPressed: _busy ? null : () => _decide(true),
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Approve charity'),
                ),
                OutlinedButton.icon(
                  onPressed: _busy ? null : () => _decide(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: colorScheme.error,
                    side: BorderSide(color: colorScheme.error),
                  ),
                  icon: const Icon(Icons.cancel_outlined),
                  label: const Text('Reject'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AdminShopsTab extends ConsumerStatefulWidget {
  const _AdminShopsTab();

  @override
  ConsumerState<_AdminShopsTab> createState() => _AdminShopsTabState();
}

class _AdminShopsTabState extends ConsumerState<_AdminShopsTab> {
  final _busyShopIds = <String>{};

  Future<void> _toggleShop({
    required String shopId,
    required String shopName,
    required bool currentlyDisabled,
  }) async {
    if (!currentlyDisabled) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: Text('Disable $shopName?'),
          content: const Text(
            'Customers will no longer see its offers and the shop will not be able to post new bags.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: LastBiteColors.error,
                foregroundColor: Colors.white,
              ),
              child: const Text('Disable shop'),
            ),
          ],
        ),
      );
      if (confirmed != true) return;
    }

    setState(() => _busyShopIds.add(shopId));
    try {
      await ref
          .read(adminServiceProvider)
          .setShopDisabled(shopId: shopId, disabled: !currentlyDisabled);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              currentlyDisabled
                  ? '$shopName re-enabled.'
                  : '$shopName disabled.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update shop: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busyShopIds.remove(shopId));
    }
  }

  @override
  Widget build(BuildContext context) =>
      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('shops').snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const _AdminMessage(
              'Could not load shops. Check your connection and admin access.',
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final docs = snapshot.data!.docs;
          if (docs.isEmpty) {
            return const _AdminMessage('No shops registered yet.');
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: docs.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data();
              final name = data['name'] as String? ?? 'Local shop';
              final city = data['city'] as String? ?? '';
              final address = data['address'] as String? ?? '';
              final hours = data['openingHours'] as String? ?? '';
              final isDisabled = data['disabled'] == true;
              final busy = _busyShopIds.contains(doc.id);

              return DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  border: Border.all(
                    color: isDisabled
                        ? LastBiteColors.error
                        : Theme.of(context).colorScheme.outline,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            name,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          _StatusChip(
                            label: isDisabled ? 'Disabled' : 'Active',
                            color: isDisabled
                                ? LastBiteColors.error
                                : LastBiteColors.leaf,
                            textColor: Colors.white,
                          ),
                        ],
                      ),
                      if (city.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(city),
                      ],
                      if (address.isNotEmpty) Text(address),
                      if (hours.isNotEmpty)
                        Text(
                          'Hours: $hours',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isDisabled ? 'Shop disabled' : 'Shop enabled',
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                                Text(
                                  isDisabled
                                      ? 'Hidden from customers'
                                      : 'Visible to customers',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (busy) ...[
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            const SizedBox(width: 8),
                          ],
                          Switch.adaptive(
                            value: !isDisabled,
                            activeTrackColor: LastBiteColors.indigo,
                            onChanged: busy
                                ? null
                                : (_) => _toggleShop(
                                    shopId: doc.id,
                                    shopName: name,
                                    currentlyDisabled: isDisabled,
                                  ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      );
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.label,
    required this.color,
    required this.textColor,
  });

  final String label;
  final Color color;
  final Color textColor;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: color,
      borderRadius: BorderRadius.circular(20),
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}

class _AdminMessage extends StatelessWidget {
  const _AdminMessage(this.message);
  final String message;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center),
    ),
  );
}

