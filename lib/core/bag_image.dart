import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

class BagImage extends StatelessWidget {
  const BagImage({
    super.key,
    required this.bagId,
    required this.category,
    this.height = 150,
  });
  final String bagId;
  final String category;
  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('bagImages')
          .doc(bagId)
          .snapshots(),
      builder: (context, snapshot) {
        final bytes = snapshot.data?.data()?['bytes'];
        if (bytes is Blob) {
          return ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Image.memory(
              bytes.bytes,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => _fallback(context),
            ),
          );
        }
        return _fallback(context);
      },
    ),
  );

  Widget _fallback(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.primaryContainer,
      borderRadius: BorderRadius.circular(10),
    ),
    child: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.bakery_dining_outlined,
            size: 36,
            color: Theme.of(context).colorScheme.primary,
          ),
          const SizedBox(height: 6),
          Text(
            () {
              final clean = category.trim();
              final label = clean.isEmpty
                  ? 'Food'
                  : '${clean[0].toUpperCase()}${clean.substring(1)}';
              return '$label bag';
            }(),
          ),
        ],
      ),
    ),
  );
}
