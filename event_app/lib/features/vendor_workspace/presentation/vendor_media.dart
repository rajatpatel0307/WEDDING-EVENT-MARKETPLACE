import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/utils/request_cancellation.dart';
import '../../../core/presentation/app_feedback.dart';
import '../../../core/utils/transaction_id.dart';
import '../../auth/auth_ui.dart';
import '../../invoices/invoices_ui.dart';
import '../vendor_workspace.dart';
import 'vendor_providers.dart';
import 'vendor_widgets.dart';

class VendorExportButton extends ConsumerStatefulWidget {
  const VendorExportButton({super.key});
  @override
  ConsumerState<VendorExportButton> createState() => _ExportState();
}

class _ExportState extends ConsumerState<VendorExportButton> {
  bool busy = false;
  double? progress;
  @override
  Widget build(BuildContext context) => OutlinedButton.icon(
    icon: const Icon(AppIcons.share),
    label: Text(
      busy
          ? 'Downloading ${progress == null ? '' : (progress! * 100).round()}%'
          : 'Export services',
    ),
    onPressed: busy
        ? null
        : () async {
            final owner = ref.read(vendorIdentityProvider);
            setState(() => busy = true);
            try {
              final file = await ref
                  .read(privateFilesProvider)
                  .download(
                    '/api/vendor/services/export',
                    extension: 'csv',
                    mimeTypes: {'text/csv'},
                    progress: (v) {
                      if (mounted) setState(() => progress = v);
                    },
                  );
              if (!context.mounted ||
                  owner != ref.read(vendorIdentityProvider)) {
                return;
              }
              final box = context.findRenderObject() as RenderBox?;
              await SharePlus.instance.share(
                ShareParams(
                  files: [
                    XFile(
                      file.path,
                      mimeType: 'text/csv',
                      name: 'vendor-services.csv',
                    ),
                  ],
                  sharePositionOrigin: box == null
                      ? null
                      : box.localToGlobal(Offset.zero) & box.size,
                ),
              );
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const AppSnackBar(
                    content: Text(
                      'Unable to export services. Please try again.',
                    ),
                  ),
                );
              }
            } finally {
              if (mounted) setState(() => busy = false);
            }
          },
  );
}

final vendorImageProvider = FutureProvider.autoDispose
    .family<Uint8List, String>(
      (ref, id) => requireVendor(ref).mediaBytes(id, vendorCancellation(ref)),
    );

class VendorMediaPreview extends ConsumerWidget {
  const VendorMediaPreview({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(vendorImageProvider(id))
      .when(
        loading: () => const SizedBox(
          height: 120,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => TextButton(
          onPressed: () => ref.invalidate(vendorImageProvider(id)),
          child: const Text('Retry image preview'),
        ),
        data: (bytes) => Image.memory(
          bytes,
          height: 180,
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => const Text('Image preview unavailable'),
        ),
      );
}

class VendorMediaScreen extends ConsumerStatefulWidget {
  const VendorMediaScreen({super.key, this.serviceId});
  final String? serviceId;
  @override
  ConsumerState<VendorMediaScreen> createState() => _MediaState();
}

class _MediaState extends ConsumerState<VendorMediaScreen> {
  int page = 1;
  String purpose = 'Portfolio';
  double? progress;
  bool picking = false;
  final cancellation = RequestCancellation();
  @override
  void dispose() {
    cancellation.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vendor = ref.watch(authSessionProvider).asData?.value?.vendor;
    final id = widget.serviceId ?? vendor?.id,
        type = widget.serviceId == null ? 'Vendor' : 'Service';
    if (id == null) {
      return const VendorScaffold(
        title: 'Media Library',
        child: Center(child: Text('Vendor profile required.')),
      );
    }
    final provider = vendorDataProvider(
          vendorRead(
            '/media',
            area: VendorArea.media,
            query: {
              'category': type,
              'entityId': id,
              'page': page,
              'pageSize': 30,
            },
          ),
        ),
        state = ref.watch(vendorMutationProvider('/media/$id')),
        metadata = vendorDataProvider(
          vendorRead('/media/metadata', area: VendorArea.media),
        );
    return VendorScaffold(
      title: 'Media Library',
      child: ListView(
        padding: vendorPagePadding(context),
        children: [
          const VendorHeading(
            'Media Library',
            description: 'Your business portfolio, logo and listing images.',
          ),
          VendorAsync(
            value: ref.watch(metadata),
            retry: () => ref.invalidate(metadata),
            builder: (raw) {
              final meta = vendorObject(raw);
              return VendorPanel(
                title: 'Upload media',
                icon: AppIcons.image,
                children: [
                  Text(
                    'JPEG, PNG or WebP · up to ${meta['maxMb']} MB · ${meta['maxPerEntity']} images per entity.',
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: purpose,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Image purpose',
                    ),
                    items: [
                      for (final p
                          in type == 'Vendor'
                              ? [
                                  'Logo',
                                  'Cover',
                                  'Gallery',
                                  'Portfolio',
                                  'Office',
                                  'Team',
                                ]
                              : ['Cover', 'Gallery', 'Portfolio'])
                        DropdownMenuItem(value: p, child: Text(p)),
                    ],
                    onChanged: (v) => setState(() => purpose = v!),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: picking || state.busy || state.unknown
                        ? null
                        : () => pick(
                            type,
                            id,
                            (num.tryParse('${meta['maxMb']}') ?? 5).toInt(),
                          ),
                    icon: const Icon(AppIcons.image),
                    label: const Text('Select & upload image'),
                  ),
                ],
              );
            },
          ),
          if (progress != null) LinearProgressIndicator(value: progress),
          VendorMutationNotice(state),
          OutlinedButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('Refresh media'),
          ),
          VendorAsync(
            value: ref.watch(provider),
            retry: () => ref.invalidate(provider),
            builder: (raw) {
              final d = VendorPage.fromJson(vendorObject(raw));
              return Column(
                children: [
                  if (d.rows.isEmpty) vendorEmpty('No images uploaded yet.'),
                  VendorResponsiveGrid(
                    columns: 3,
                    minWidth: 280,
                    children: [
                      for (final entry in d.rows.indexed)
                        VendorPanel(
                          title: vendorText(entry.$2['fileName']),
                          children: [
                            if (entry.$2['uploadStatus'] == 'Ready')
                              VendorMediaPreview(
                                id: vendorText(entry.$2['id']),
                              ),
                            VendorBadge(vendorText(entry.$2['uploadStatus'])),
                            vendorPair('Purpose', entry.$2['purpose']),
                            if (vendorFlag(entry.$2['primary']))
                              const VendorBadge('Primary'),
                            Wrap(
                              spacing: 7,
                              runSpacing: 7,
                              children: [
                                OutlinedButton(
                                  onPressed: state.busy || state.unknown
                                      ? null
                                      : () => change(
                                          id,
                                          '/media/${entry.$2['id']}/primary',
                                          'PATCH',
                                          {},
                                        ),
                                  child: const Text('Set primary'),
                                ),
                                OutlinedButton(
                                  onPressed: state.busy || state.unknown
                                      ? null
                                      : () async {
                                          final name =
                                              await vendorReviewFilename(
                                                context,
                                                vendorText(
                                                  entry.$2['fileName'],
                                                ),
                                              );
                                          if (name != null) {
                                            await change(
                                              id,
                                              '/media/${entry.$2['id']}',
                                              'PATCH',
                                              {'fileName': name},
                                            );
                                          }
                                        },
                                  child: const Text('Rename'),
                                ),
                                if (entry.$1 > 0 && d.total <= d.pageSize)
                                  OutlinedButton(
                                    onPressed: state.busy || state.unknown
                                        ? null
                                        : () async {
                                            final order = d.rows
                                                .map((r) => vendorText(r['id']))
                                                .toList();
                                            final item = order.removeAt(
                                              entry.$1,
                                            );
                                            order.insert(entry.$1 - 1, item);
                                            await change(
                                              id,
                                              '/media/reorder',
                                              'PATCH',
                                              {
                                                'entityType': type,
                                                'entityId': id,
                                                'ids': order,
                                              },
                                            );
                                          },
                                    child: const Text('Move earlier'),
                                  ),
                                TextButton(
                                  onPressed:
                                      state.busy || state.unknown || picking
                                      ? null
                                      : () => pick(
                                          type,
                                          id,
                                          5,
                                          replaceId: vendorText(entry.$2['id']),
                                          replacementPurpose: vendorText(
                                            entry.$2['purpose'],
                                          ),
                                        ),
                                  child: const Text('Replace image'),
                                ),
                                TextButton(
                                  onPressed: state.busy || state.unknown
                                      ? null
                                      : () async {
                                          final reason = await vendorReason(
                                            context,
                                            'Delete image?',
                                            required: false,
                                          );
                                          if (reason != null) {
                                            await change(
                                              id,
                                              '/media/${entry.$2['id']}',
                                              'DELETE',
                                              {},
                                            );
                                          }
                                        },
                                  child: const Text('Delete'),
                                ),
                              ],
                            ),
                          ],
                        ),
                    ],
                  ),
                  VendorPager(data: d, change: (p) => setState(() => page = p)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> change(
    String id,
    String path,
    String method,
    Map<String, Object?> body,
  ) async {
    await ref
        .read(vendorMutationProvider('/media/$id').notifier)
        .run(path, method, body, area: VendorArea.media);
    ref.invalidate(vendorImageProvider);
  }

  Future<void> pick(
    String type,
    String id,
    int maxMb, {
    String? replaceId,
    String? replacementPurpose,
  }) async {
    final owner = ref.read(vendorIdentityProvider);
    setState(() => picking = true);
    try {
      final file = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        maxWidth: 2400,
        imageQuality: 90,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (!mounted || owner != ref.read(vendorIdentityProvider)) return;
      if (bytes.isEmpty || bytes.length > maxMb * 1024 * 1024) {
        throw FormatException('Choose an image under $maxMb MB.');
      }
      final png =
              bytes.length >= 8 &&
              bytes[0] == 137 &&
              bytes[1] == 80 &&
              bytes[2] == 78 &&
              bytes[3] == 71,
          jpeg =
              bytes.length >= 3 &&
              bytes[0] == 255 &&
              bytes[1] == 216 &&
              bytes[2] == 255;
      final webp =
          bytes.length >= 12 &&
          String.fromCharCodes(bytes.take(4)) == 'RIFF' &&
          String.fromCharCodes(bytes.sublist(8, 12)) == 'WEBP';
      if (!png && !jpeg && !webp) {
        throw const FormatException('Choose a JPEG, PNG or WebP image.');
      }
      setState(() => progress = 0);
      await ref
          .read(vendorMutationProvider('/media/$id').notifier)
          .run(
            '/media/upload',
            'POST',
            {
              'requestKey': transactionId(),
              'entityType': type,
              'entityId': id,
              'purpose': replacementPurpose ?? purpose,
              'replaceId': ?replaceId,
              'fileName': file.name,
              'mimeType': png
                  ? 'image/png'
                  : jpeg
                  ? 'image/jpeg'
                  : 'image/webp',
              'base64': base64Encode(bytes),
            },
            area: VendorArea.media,
            cancel: cancellation,
            progress: (v) {
              if (mounted && owner == ref.read(vendorIdentityProvider)) {
                setState(() => progress = v);
              }
            },
          );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          AppSnackBar(
            content: Text(
              e is FormatException ? e.message : 'Unable to select this image.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          picking = false;
          progress = null;
        });
      }
    }
  }
}

Future<String?> vendorReviewFilename(
  BuildContext context,
  String initial,
) async {
  var name = initial;
  final form = GlobalKey<FormState>();
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Rename image'),
      content: Form(
        key: form,
        child: TextFormField(
          initialValue: initial,
          maxLength: 255,
          onChanged: (v) => name = v.trim(),
          validator: (v) =>
              (v ?? '').trim().isEmpty ? 'Enter a file name' : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Close'),
        ),
        FilledButton(
          onPressed: () {
            if (form.currentState!.validate()) Navigator.pop(context, name);
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}
