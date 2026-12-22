import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../auth.dart';
import '../viewmodels/auth_form_view_model.dart';
import '../viewmodels/session_controller.dart';
import '../widgets/auth_components.dart';
import '../widgets/profile_photo_picker.dart';

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key, this.vendor = false});
  final bool vendor;
  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _first = TextEditingController(),
      _last = TextEditingController(),
      _email = TextEditingController(),
      _phone = TextEditingController(),
      _password = TextEditingController(),
      _confirm = TextEditingController();
  late bool _vendor;
  bool _terms = false, _privacy = false;
  String? _termsVersion, _privacyVersion, _localError;
  @override
  void initState() {
    super.initState();
    _vendor = widget.vendor;
  }

  @override
  void dispose() {
    for (final c in [_first, _last, _email, _phone, _password, _confirm]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _localError = null);
    if (!_form.currentState!.validate()) return;
    if (!_terms || !_privacy) {
      setState(
        () => _localError =
            'Please agree to the Terms & Conditions and Privacy Policy.',
      );
      return;
    }
    final result = await ref
        .read(authFormProvider('register').notifier)
        .submit(
          (repo, cancel) => repo.register(
            RegistrationInput(
              firstName: _first.text,
              lastName: _last.text,
              email: _email.text,
              phone: _phone.text,
              password: _password.text,
              confirmPassword: _confirm.text,
              terms: _terms,
              privacy: _privacy,
              vendor: _vendor,
              termsVersionId: _termsVersion,
              privacyVersionId: _privacyVersion,
              profilePhotoToken: _vendor
                  ? null
                  : ref
                        .read(profilePhotoProvider(_email.text.trim()))
                        .asData
                        ?.value
                        ?.token,
            ),
            cancel,
          ),
        );
    if (!mounted || result == null) return;
    ref
        .read(authFlowProvider.notifier)
        .identify(_email.text.trim(), vendor: _vendor);
    _password.clear();
    _confirm.clear();
    showAppSnackbar(context, result.message);
    context.go('/auth/verify-email');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authFormProvider('register'));
    final legal = ref.watch(legalVersionsProvider);
    final photo = ref.watch(profilePhotoProvider(_email.text.trim()));
    final uploading = !_vendor && photo.isLoading;
    return AuthScaffold(
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthEyebrow('LET’S MAKE SOMETHING BEAUTIFUL'),
              AuthTitle(
                _vendor ? 'Grow with MarryNest.' : 'Your story begins here.',
              ),
              AuthIntro(
                _vendor
                    ? 'Create your account, then complete your business profile from your dashboard.'
                    : 'A little about you. A world of possibilities.',
              ),
              Row(
                children: [
                  for (final vendor in [false, true])
                    Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(right: vendor ? 0 : 8),
                        child: OutlinedButton(
                          onPressed: state.isLoading || uploading
                              ? null
                              : () {
                                  setState(() => _vendor = vendor);
                                  ref.invalidate(authFormProvider('register'));
                                },
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _vendor == vendor
                                ? AppColors.authRoleSelected
                                : Colors.white,
                            foregroundColor: _vendor == vendor
                                ? AppColors.authLink
                                : AppColors.muted,
                            side: BorderSide(
                              color: _vendor == vendor
                                  ? AppColors.authRoleBorder
                                  : AppColors.authRoleIdleBorder,
                            ),
                            padding: const EdgeInsets.all(10),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                vendor ? AppIcons.store : AppIcons.heart,
                                size: 18,
                              ),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      vendor ? 'Vendor' : 'Customer',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                    Text(
                                      vendor
                                          ? 'Offer your services'
                                          : 'Plan your celebration',
                                      style: const TextStyle(fontSize: 8),
                                    ),
                                  ],
                                ),
                              ),
                              if (_vendor == vendor)
                                const Icon(AppIcons.check, size: 15),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              AuthErrorBox(error: state.error, message: _localError),
              _FieldPair(
                first: AuthField(
                  label: 'First Name',
                  name: 'firstName',
                  controller: _first,
                  maxLength: 100,
                  validator: AuthValidators.name,
                  autofillHints: const [AutofillHints.givenName],
                  enabled: !state.isLoading,
                ),
                second: AuthField(
                  label: 'Last Name',
                  name: 'lastName',
                  controller: _last,
                  maxLength: 100,
                  validator: AuthValidators.name,
                  autofillHints: const [AutofillHints.familyName],
                  enabled: !state.isLoading,
                ),
              ),
              AuthField(
                label: 'Email',
                name: 'email',
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                placeholder: 'you@example.com',
                maxLength: 320,
                validator: AuthValidators.email,
                autofillHints: const [AutofillHints.email],
                enabled: !state.isLoading && !uploading,
                onChanged: (_) => setState(() {}),
              ),
              if (!_vendor)
                ProfilePhotoPicker(
                  email: _email.text.trim(),
                  enabled: !state.isLoading,
                ),
              AuthField(
                label: 'Phone Number',
                name: 'phone',
                controller: _phone,
                keyboardType: TextInputType.phone,
                placeholder: '+919876543210',
                maxLength: 16,
                validator: AuthValidators.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                hint: 'Include your country code, without spaces.',
                enabled: !state.isLoading,
              ),
              _FieldPair(
                first: AuthField(
                  label: 'Password',
                  name: 'password',
                  controller: _password,
                  password: true,
                  maxLength: 72,
                  validator: AuthValidators.password,
                  autofillHints: const [AutofillHints.newPassword],
                  enabled: !state.isLoading,
                ),
                second: AuthField(
                  label: 'Confirm Password',
                  name: 'confirmPassword',
                  controller: _confirm,
                  password: true,
                  maxLength: 72,
                  validator: (v) => v != _password.text
                      ? 'Passwords do not match.'
                      : AuthValidators.password(v),
                  autofillHints: const [AutofillHints.newPassword],
                  enabled: !state.isLoading,
                ),
              ),
              const PasswordGuidance(),
              legal.when(
                loading: () => const LinearProgressIndicator(
                  semanticsLabel: 'Loading legal document versions',
                ),
                error: (e, _) => Column(
                  children: [
                    AuthErrorBox(error: e),
                    TextButton(
                      onPressed: () => ref.invalidate(legalVersionsProvider),
                      child: const Text('Try again'),
                    ),
                  ],
                ),
                data: (_) => const SizedBox.shrink(),
              ),
              _Agreement(
                label: 'Terms & Conditions',
                value: _terms,
                onLink: () => context.push('/terms'),
                onChanged: !legal.hasValue || state.isLoading
                    ? null
                    : (value) => setState(() {
                        _terms = value;
                        _termsVersion = value
                            ? legal.value!
                                  .where((v) => v.type == 'terms')
                                  .firstOrNull
                                  ?.id
                            : null;
                      }),
              ),
              _Agreement(
                label: 'Privacy Policy',
                value: _privacy,
                onLink: () => context.push('/privacy'),
                onChanged: !legal.hasValue || state.isLoading
                    ? null
                    : (value) => setState(() {
                        _privacy = value;
                        _privacyVersion = value
                            ? legal.value!
                                  .where((v) => v.type == 'privacy')
                                  .firstOrNull
                                  ?.id
                            : null;
                      }),
              ),
              const SizedBox(height: 12),
              AuthSubmit(
                label: 'Create account',
                busy: state.isLoading,
                enabled: !uploading && legal.hasValue,
                onPressed: _submit,
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Flexible(
                    child: Text(
                      'Already part of MarryNest?',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/auth/login'),
                    child: const Text(
                      'Sign in',
                      style: TextStyle(fontSize: 11, color: AppColors.authLink),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FieldPair extends StatelessWidget {
  const _FieldPair({required this.first, required this.second});
  final Widget first, second;
  @override
  Widget build(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(12) > 19
      ? Column(children: [first, second])
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: first),
            const SizedBox(width: 10),
            Expanded(child: second),
          ],
        );
}

class _Agreement extends StatelessWidget {
  const _Agreement({
    required this.label,
    required this.value,
    required this.onChanged,
    required this.onLink,
  });
  final String label;
  final bool value;
  final ValueChanged<bool>? onChanged;
  final VoidCallback onLink;
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Checkbox(
        value: value,
        onChanged: onChanged == null ? null : (v) => onChanged!(v ?? false),
        activeColor: AppColors.primary,
      ),
      Expanded(
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            const Text('I agree to the ', style: TextStyle(fontSize: 11)),
            TextButton(
              onPressed: onLink,
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.authLink,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );
}
