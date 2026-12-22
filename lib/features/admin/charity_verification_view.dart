import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models.dart';
import '../../core/providers.dart';
import '../../core/theme.dart';

class CharityVerificationView extends ConsumerStatefulWidget {
  const CharityVerificationView({super.key, required this.profile});
  final AppProfile profile;

  @override
  ConsumerState<CharityVerificationView> createState() =>
      _CharityVerificationViewState();
}

class _CharityVerificationViewState
    extends ConsumerState<CharityVerificationView> {
  final _titleController = TextEditingController(
    text: 'NGO Registration Certificate',
  );
  Uint8List? _pendingBytes;
  bool _picking = false;
  bool _submitting = false;
  String? _error;
  String? _success;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _pickDocument(ImageSource source) async {
    if (_picking || _submitting) return;
    setState(() {
      _picking = true;
      _error = null;
      _success = null;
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
        if (mounted) {
          setState(
            () => _error =
                'Document photo could not be compressed under 160 KB. Try a clearer, tighter photo.',
          );
        }
        return;
      }
      if (mounted) {
        setState(() => _pendingBytes = compressed);
      }
    } catch (_) {
      if (mounted) {
        setState(
          () => _error = 'Could not read that photo. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _submit() async {
    if (_submitting) return;
    setState(() {
      _submitting = true;
      _error = null;
      _success = null;
    });
    try {
      final draft = CharityDocumentDraft(
        title: _titleController.text,
        documentBytes: _pendingBytes,
      );
      await ref.read(adminServiceProvider).submitCharityDocument(draft);
      if (mounted) {
        setState(() {
          _pendingBytes = null;
          _success =
              'Document uploaded. An admin will review it shortly. This screen updates automatically once approved.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = e.toString());
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  String _formatDate(BuildContext context, Timestamp? ts) {
    if (ts == null) return 'Just now';
    final d = ts.toDate().toLocal();
    final time = TimeOfDay.fromDateTime(d).format(context);
    return '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')} $time';
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.profile;
    final rejected = profile.charityReviewStatus == 'rejected';
    final colorScheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Icon(
            rejected ? Icons.error_outline : Icons.hourglass_top,
            size: 52,
            color: rejected ? colorScheme.error : colorScheme.primary,
          ),
          const SizedBox(height: 12),
          Text(
            rejected ? 'Verification rejected' : 'Approval pending',
            style: Theme.of(context).textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            'Hello, ${profile.displayName}',
            style: Theme.of(context).textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            rejected
                ? 'Please upload an updated verification document so an admin can review your charity again.'
                : 'Upload your NGO or orphanage registration document for admin verification. Once approved, this screen unlocks free donations automatically.',
            textAlign: TextAlign.center,
          ),
          if (profile.charityReviewNote.trim().isNotEmpty) ...[
            const SizedBox(height: 14),
            DecoratedBox(
              decoration: BoxDecoration(
                color: rejected
                    ? colorScheme.error.withValues(alpha: 0.1)
                    : colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: rejected
                      ? LastBiteColors.error
                      : colorScheme.outlineVariant,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Admin note',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: rejected
                            ? colorScheme.error
                            : colorScheme.onPrimaryContainer,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(profile.charityReviewNote),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 20),
          Text(
            'Uploaded document',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance
                .collection('charityDocuments')
                .doc(profile.uid)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Text(
                  'Could not load uploaded document. Check your connection and try again.',
                  style: TextStyle(color: colorScheme.error),
                );
              }
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(16),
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
                    child: Text('No verification document uploaded yet.'),
                  ),
                );
              }
              final title = data['documentTitle'] as String? ?? 'Document';
              final submittedAt = data['submittedAt'] as Timestamp?;
              return DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(color: colorScheme.outline),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Uploaded ${_formatDate(context, submittedAt)}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          bytes.bytes,
                          width: double.infinity,
                          height: 180,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => const Padding(
                            padding: EdgeInsets.all(12),
                            child: Text('Could not display document preview.'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 24),
          Text(
            'Upload or replace document',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.words,
            maxLength: 120,
            decoration: const InputDecoration(
              labelText: 'Document title',
              hintText: 'NGO Registration Certificate',
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                onPressed: _picking || _submitting
                    ? null
                    : () => _pickDocument(ImageSource.camera),
                icon: const Icon(Icons.camera_alt_outlined),
                label: const Text('Camera'),
              ),
              OutlinedButton.icon(
                onPressed: _picking || _submitting
                    ? null
                    : () => _pickDocument(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Gallery'),
              ),
            ],
          ),
          if (_picking) ...[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_pendingBytes != null) ...[
            const SizedBox(height: 12),
            Text(
              'Selected preview (${(_pendingBytes!.length / 1024).toStringAsFixed(0)} KB)',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.memory(
                _pendingBytes!,
                width: double.infinity,
                height: 180,
                fit: BoxFit.cover,
              ),
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: colorScheme.error)),
          ],
          if (_success != null) ...[
            const SizedBox(height: 12),
            Text(_success!, style: TextStyle(color: colorScheme.primary)),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _submitting || _picking ? null : _submit,
              child: _submitting
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Submit document'),
            ),
          ),
        ],
      ),
    );
  }
}

