import '../../../core/theme/app_icons.dart';
import '../../../core/presentation/app_feedback.dart';

import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfx/pdfx.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/di/providers.dart';
import '../../../core/network/private_files.dart';
import '../../../shared/widgets/workspace_widgets.dart';
import '../../auth/auth_ui.dart';

final privateFilesProvider = Provider<PrivateFiles>((ref) {
  ref.watch(communicationIdentityProvider);
  final files = PrivateFiles(
    ref.watch(apiClientProvider),
    () => ref.read(authSessionProvider.notifier).refreshSession(),
    role: ref.watch(authSessionProvider).asData?.value?.role ?? 'Customer',
  );
  ref.onDispose(files.dispose);
  return files;
});

class DocumentScreen extends ConsumerStatefulWidget {
  const DocumentScreen({
    super.key,
    required this.path,
    this.title = 'Document',
    this.extension = 'pdf',
  });
  final String path, title, extension;
  @override
  ConsumerState<DocumentScreen> createState() => _DocumentScreenState();
}

class _DocumentScreenState extends ConsumerState<DocumentScreen> {
  File? file;
  PdfController? pdf;
  Object? error;
  double progress = 0;
  bool busy = false;
  int generation = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => load());
  }

  @override
  void dispose() {
    pdf?.dispose();
    super.dispose();
  }

  Future<void> load() async {
    if (busy) return;
    final current = ++generation,
        owner = ref.read(communicationIdentityProvider);
    if (owner == null) return;
    setState(() {
      pdf?.dispose();
      pdf = null;
      busy = true;
      error = null;
      file = null;
    });
    try {
      final result = await ref
          .read(privateFilesProvider)
          .download(
            widget.path,
            extension: widget.extension,
            mimeTypes: widget.extension == 'pdf'
                ? {'application/pdf'}
                : {'image/png', 'image/jpeg'},
            progress: (p) {
              if (mounted && current == generation) {
                setState(() => progress = p);
              }
            },
          );
      if (mounted &&
          current == generation &&
          owner == ref.read(communicationIdentityProvider)) {
        setState(() {
          file = result;
          if (widget.extension == 'pdf') {
            pdf = PdfController(document: PdfDocument.openFile(result.path));
          }
        });
      }
    } catch (e) {
      if (mounted && current == generation) setState(() => error = e);
    } finally {
      if (mounted && current == generation) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(communicationIdentityProvider, (_, _) {
      generation++;
      if (mounted) {
        setState(() {
          file = null;
          pdf?.dispose();
          pdf = null;
          busy = false;
          error = StateError('Sign in to view your document.');
        });
      }
    });
    return WorkspaceScaffold(
      allowVendor: true,
      title: widget.title,
      actions: [
        if (file != null)
          IconButton(
            tooltip: 'Share document',
            icon: const Icon(AppIcons.share),
            onPressed: () async {
              final box = context.findRenderObject() as RenderBox?;
              try {
                await SharePlus.instance.share(
                  ShareParams(
                    files: [XFile(file!.path)],
                    sharePositionOrigin: box == null
                        ? null
                        : box.localToGlobal(Offset.zero) & box.size,
                  ),
                );
              } catch (_) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const AppSnackBar(
                      content: Text('Unable to share this document.'),
                    ),
                  );
                }
              }
            },
          ),
      ],
      child: busy
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(
                    value: progress > 0 ? progress : null,
                  ),
                  const SizedBox(height: 14),
                  const Text('Downloading private document…'),
                ],
              ),
            )
          : error != null
          ? Padding(
              padding: const EdgeInsets.all(21),
              child: WorkspaceProblem(
                message: 'Unable to open this document. Check availability and try again.',
                retry: load,
              ),
            )
          : file == null
          ? const SizedBox.shrink()
          : widget.extension == 'pdf'
          ? PdfView(
              controller: pdf!,
              onDocumentError: (e) {
                if (mounted) setState(() => error = e);
              },
            )
          : InteractiveViewer(child: Image.file(file!)),
    );
  }
}
