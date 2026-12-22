import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../design_system/components/ui_components.dart';
import '../viewmodels/auth_form_view_model.dart';

class LegalScreen extends ConsumerWidget {
  const LegalScreen({super.key, required this.type});
  final String type;
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: MarryNestAppBar(
      title: type == 'terms' ? 'Terms & Conditions' : 'Privacy Policy',
    ),
    body: SafeArea(
      child: ref
          .watch(legalDocumentProvider(type))
          .when(
            loading: () => const LoadingIndicator(label: 'Loading document'),
            error: (e, _) => SingleChildScrollView(
              child: ErrorState(
                error: e,
                onRetry: () => ref.invalidate(legalDocumentProvider(type)),
              ),
            ),
            data: (document) => ListView(
              padding: AppSpace.page,
              children: [
                const Text(
                  'THE DETAILS THAT MATTER',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 3,
                    color: AppColors.eyebrow,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  document.title,
                  style: AppTypography.display.copyWith(fontSize: 34),
                ),
                Text('Version ${document.version}'),
                const SizedBox(height: 22),
                SelectableText(document.introduction),
                for (var i = 0; i < document.sections.length; i++)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i + 1}. ${document.sections[i].title}',
                          style: AppTypography.display.copyWith(fontSize: 25),
                        ),
                        const SizedBox(height: 14),
                        SelectableText(
                          document.sections[i].body,
                          style: const TextStyle(
                            fontSize: 15,
                            height: 1.75,
                            color: AppColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
    ),
  );
}
