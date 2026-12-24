import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../auth.dart';
import '../viewmodels/auth_form_view_model.dart';
import 'auth_components.dart';

class ProfilePhotoPicker extends ConsumerWidget {
  const ProfilePhotoPicker({
    super.key,
    required this.email,
    this.enabled = true,
  });
  final String email;
  final bool enabled;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(profilePhotoProvider(email));
    final value = state.asData?.value;
    final url = ref.watch(appConfigProvider).mediaUrl(value?.url);
    final canChoose =
        enabled && !state.isLoading && AuthValidators.email(email) == null;
    Future<void> choosePhoto() async {
      final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (picked == null || !context.mounted) return;
      final controller = ref.read(profilePhotoProvider(email).notifier);
      if (await picked.length() > 5 * 1024 * 1024) {
        controller.reject();
        return;
      }
      final bytes = await picked.readAsBytes();
      if (!context.mounted) return;
      await ref.read(profilePhotoProvider(email).notifier).upload(bytes);
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.authInvite,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.authInviteBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                LayoutBuilder(
                  builder: (context, bounds) {
                    final stacked =
                        bounds.maxWidth < 260 ||
                        MediaQuery.textScalerOf(context).scale(12) > 18;
                    final details = Row(
                      children: [
                        ClipOval(
                          child: SizedBox.square(
                            dimension: 42,
                            child: url == null
                                ? const ColoredBox(
                                    color: AppColors.blush,
                                    child: Icon(
                                      AppIcons.user,
                                      color: AppColors.authIcon,
                                      size: 20,
                                    ),
                                  )
                                : Image.network(
                                    url,
                                    fit: BoxFit.cover,
                                    semanticLabel: 'Profile photo',
                                    errorBuilder: (_, _, _) =>
                                        const Icon(AppIcons.user),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'Profile photo (optional)',
                            style: TextStyle(
                              fontSize: 11,
                              height: 1.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.authText,
                            ),
                          ),
                        ),
                      ],
                    );
                    final button = OutlinedButton(
                      onPressed: canChoose ? choosePhoto : null,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 9,
                        ),
                        minimumSize: const Size(44, 44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        state.isLoading
                            ? 'Uploading photo…'
                            : value != null
                            ? 'Change photo'
                            : 'Choose file',
                        style: const TextStyle(fontSize: 11),
                      ),
                    );
                    return stacked
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              details,
                              const SizedBox(height: 8),
                              button,
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(child: details),
                              const SizedBox(width: 10),
                              button,
                            ],
                          );
                  },
                ),
                const SizedBox(height: 8),
                Text(
                  AuthValidators.email(email) != null
                      ? 'Add your email to enable uploads. PNG or JPEG, up to 5 MB. Your photo is public.'
                      : 'PNG or JPEG, up to 5 MB. Your profile photo is public.',
                  style: const TextStyle(
                    fontSize: 10,
                    height: 1.6,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          AuthErrorBox(error: state.error),
        ],
      ),
    );
  }
}
