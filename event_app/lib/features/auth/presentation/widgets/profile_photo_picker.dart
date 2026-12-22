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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (url != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: ClipOval(
              child: Image.network(
                url,
                width: 96,
                height: 96,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.square(
                  dimension: 96,
                  child: Icon(AppIcons.user),
                ),
              ),
            ),
          ),
        const Text(
          'Profile photo (optional)',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.authText,
          ),
        ),
        OutlinedButton.icon(
          onPressed:
              !enabled || state.isLoading || AuthValidators.email(email) != null
              ? null
              : () async {
                  final picked = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                  );
                  if (picked == null || !context.mounted) return;
                  final controller = ref.read(
                    profilePhotoProvider(email).notifier,
                  );
                  if (await picked.length() > 5 * 1024 * 1024) {
                    controller.reject();
                    return;
                  }
                  final bytes = await picked.readAsBytes();
                  if (!context.mounted) return;
                  await ref
                      .read(profilePhotoProvider(email).notifier)
                      .upload(bytes);
                },
          icon: const Icon(AppIcons.image, size: 16),
          label: Text(state.isLoading ? 'Uploading photo…' : 'Choose file'),
        ),
        const Padding(
          padding: EdgeInsets.only(bottom: 12),
          child: Text(
            'PNG or JPEG, up to 5 MB. Your profile photo is public.',
            style: TextStyle(fontSize: 10, color: AppColors.authText),
          ),
        ),
        AuthErrorBox(error: state.error),
      ],
    );
  }
}
