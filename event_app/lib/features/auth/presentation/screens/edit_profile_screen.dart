import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/di/providers.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/request_cancellation.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../auth.dart';
import '../viewmodels/session_controller.dart';
import '../widgets/auth_components.dart';

final profileImagePickerProvider = Provider<Future<Uint8List?> Function()>(
  (ref) => () async {
    final file = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (file == null) return null;
    if (await file.length() > 5 * 1024 * 1024) {
      throw const AuthFailure(
        'INVALID_IMAGE',
        'Choose a PNG or JPEG photo under 5 MB.',
      );
    }
    return file.readAsBytes();
  },
);

class EditProfileScreen extends ConsumerWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: MarryNestAppBar(title: 'Edit profile'),
    body: SafeArea(
      child: ref
          .watch(authSessionProvider)
          .when(
            loading: () => const LoadingIndicator(label: 'Loading profile…'),
            error: (error, _) => ErrorState(
              error: error,
              onRetry: () => ref.invalidate(authSessionProvider),
            ),
            data: (user) => user == null
                ? const Center(child: Text('Sign in to edit your profile.'))
                : _ProfileEditor(key: ValueKey(user.id), user: user),
          ),
    ),
  );
}

class _ProfileEditor extends ConsumerStatefulWidget {
  const _ProfileEditor({super.key, required this.user});
  final AuthUser user;
  @override
  ConsumerState<_ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends ConsumerState<_ProfileEditor> {
  final _form = GlobalKey<FormState>();
  late final _firstName = TextEditingController(text: widget.user.firstName);
  late final _lastName = TextEditingController(
    text: widget.user.lastName ?? '',
  );
  Uint8List? _photo;
  RequestCancellation? _request;
  bool _saving = false, _choosing = false;
  String? _error;

  @override
  void dispose() {
    _request?.cancel();
    _firstName.dispose();
    _lastName.dispose();
    super.dispose();
  }

  Future<void> _choosePhoto() async {
    if (_saving || _choosing) return;
    setState(() {
      _choosing = true;
      _error = null;
    });
    try {
      final bytes = await ref.read(profileImagePickerProvider)();
      if (!mounted || bytes == null) return;
      final problem = AuthValidators.profilePhoto(bytes);
      if (problem != null) throw AuthFailure('INVALID_IMAGE', problem);
      setState(() => _photo = bytes);
    } catch (error) {
      if (mounted) {
        setState(
          () => _error = error is AuthFailure
              ? error.message
              : 'Unable to open your photos. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _choosing = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _choosing || !_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    final session = ref.read(authSessionProvider.notifier);
    final generation = session.generation;
    final request = _request = RequestCancellation();
    final repository = ref.read(authRepositoryProvider);
    bool current() =>
        mounted &&
        !request.isCancelled &&
        ref.read(authSessionProvider).asData?.value?.id == widget.user.id &&
        ref.read(authSessionProvider.notifier).generation == generation;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      String? photoToken;
      if (_photo != null) {
        final upload = await repository.uploadPhoto(
          widget.user.email,
          _photo!,
          request,
        );
        if (!current()) return;
        photoToken = upload.token;
      }
      if (!current()) return;
      final result = await repository.updateProfile(
        expectedUserId: widget.user.id,
        firstName: _firstName.text.trim(),
        lastName: _lastName.text.trim(),
        profilePhotoToken: photoToken,
        cancellation: request,
      );
      if (!current()) return;
      final updated = result.user;
      if (updated == null || updated.id != widget.user.id) {
        throw const AuthFailure(
          'INVALID_RESPONSE',
          'Unable to confirm the saved profile. Please try again.',
        );
      }
      if (!session.adoptProfile(updated, generation) || !mounted) return;
      showAppSnackbar(context, 'Profile updated.');
      context.go('/account');
    } catch (error) {
      if (current()) {
        setState(
          () => _error = error is AuthFailure
              ? error.message
              : 'Unable to save your profile. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final url = ref
        .watch(appConfigProvider)
        .mediaUrl(widget.user.profilePhotoUrl);
    final fallback = const Icon(
      AppIcons.user,
      size: 38,
      color: AppColors.primary,
    );
    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.all(20),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Form(
            key: _form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    border: Border.all(color: AppColors.homeBorder),
                    borderRadius: AppRadius.photo,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.blush,
                          border: Border.all(color: AppColors.homeBorder),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: _photo != null
                            ? Image.memory(
                                _photo!,
                                fit: BoxFit.cover,
                                semanticLabel: 'Selected profile photo',
                                errorBuilder: (_, _, _) => fallback,
                              )
                            : url == null
                            ? fallback
                            : Image.network(
                                url,
                                fit: BoxFit.cover,
                                semanticLabel: 'Current profile photo',
                                errorBuilder: (_, _, _) => fallback,
                              ),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: _saving || _choosing ? null : _choosePhoto,
                        icon: const Icon(AppIcons.image, size: 18),
                        label: Text(
                          _choosing ? 'Opening photos…' : 'Change photo',
                        ),
                      ),
                      const Text(
                        'PNG or JPEG, up to 5 MB.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11, color: AppColors.muted),
                      ),
                      if (_photo != null)
                        TextButton(
                          onPressed: _saving
                              ? null
                              : () => setState(() => _photo = null),
                          child: const Text('Undo photo change'),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Your name',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.heading,
                  ),
                ),
                const SizedBox(height: 7),
                const Text(
                  'This is the name shown on your account.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.6,
                    color: AppColors.muted,
                  ),
                ),
                const SizedBox(height: 18),
                AuthField(
                  label: 'First name',
                  name: 'profileFirstName',
                  controller: _firstName,
                  validator: AuthValidators.name,
                  enabled: !_saving,
                  modern: true,
                  textInputAction: TextInputAction.next,
                ),
                AuthField(
                  label: 'Last name (optional)',
                  name: 'profileLastName',
                  controller: _lastName,
                  validator: (v) => (v?.trim().length ?? 0) > 100
                      ? 'Use no more than 100 characters.'
                      : null,
                  enabled: !_saving,
                  modern: true,
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) => _save(),
                ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
                _AccountDetails(user: widget.user),
                const SizedBox(height: 24),
                PrimaryButton(
                  label: _saving ? 'Saving profile…' : 'Save changes',
                  loading: _saving,
                  icon: AppIcons.check,
                  onPressed: _choosing ? null : _save,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () {
                          if (context.canPop()) {
                            context.pop();
                          } else {
                            context.go('/account');
                          }
                        },
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AccountDetails extends StatelessWidget {
  const _AccountDetails({required this.user});
  final AuthUser user;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: AppColors.surface,
      border: Border.all(color: AppColors.homeBorder),
      borderRadius: AppRadius.photo,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [
            Icon(AppIcons.lock, size: 17, color: AppColors.primary),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Account details',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.heading,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Text(
          'Only your name and photo can be edited.',
          style: TextStyle(fontSize: 12, height: 1.6, color: AppColors.muted),
        ),
        for (final detail in [
          ('Email', user.email),
          (
            'Phone number',
            user.phone?.trim().isNotEmpty == true
                ? user.phone!
                : 'Not provided',
          ),
          ('Account type', user.role),
          ('Account status', user.accountStatus),
          if (user.vendor case final vendor?) ...[
            ('Business name', vendor.businessName),
            ('Verification status', vendor.verificationStatus),
            ('Business status', vendor.active ? 'Active' : 'Inactive'),
          ],
        ]) ...[
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1, color: AppColors.rule),
          ),
          Text(
            detail.$1,
            style: const TextStyle(fontSize: 11, color: AppColors.muted),
          ),
          const SizedBox(height: 5),
          SelectableText(
            detail.$2,
            style: const TextStyle(
              fontSize: 13,
              height: 1.6,
              color: AppColors.ink,
            ),
          ),
        ],
      ],
    ),
  );
}
