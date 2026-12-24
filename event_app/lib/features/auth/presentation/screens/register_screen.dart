import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../auth.dart';
import '../viewmodels/auth_form_view_model.dart';
import '../viewmodels/session_controller.dart';
import '../widgets/auth_components.dart';
import '../widgets/auth_entry_scaffold.dart';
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
    return AuthEntryScaffold(
      eyebrow: 'LET’S MAKE SOMETHING BEAUTIFUL',
      title: _vendor ? 'Grow with MarryNest.' : 'Your story begins here.',
      subtitle: _vendor
          ? 'Create your account, then complete your business profile from your dashboard.'
          : 'A little about you. A world of possibilities.',
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Create your account as',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.heading,
                ),
              ),
              const SizedBox(height: 10),
              AuthRoleSelector(
                vendor: _vendor,
                onChanged: state.isLoading || uploading
                    ? null
                    : (vendor) {
                        setState(() => _vendor = vendor);
                        ref.invalidate(authFormProvider('register'));
                      },
              ),
              const SizedBox(height: 22),
              AuthErrorBox(error: state.error, message: _localError),
              const AuthEntrySection(
                title: 'Your details',
                icon: AppIcons.user,
              ),
              _FieldPair(
                first: AuthField(
                  modern: true,
                  label: 'First Name',
                  placeholder: 'First name',
                  name: 'firstName',
                  controller: _first,
                  maxLength: 100,
                  validator: AuthValidators.name,
                  autofillHints: const [AutofillHints.givenName],
                  enabled: !state.isLoading,
                ),
                second: AuthField(
                  modern: true,
                  label: 'Last Name',
                  placeholder: 'Last name',
                  name: 'lastName',
                  controller: _last,
                  maxLength: 100,
                  validator: AuthValidators.name,
                  autofillHints: const [AutofillHints.familyName],
                  enabled: !state.isLoading,
                ),
              ),
              AuthField(
                modern: true,
                label: 'Email',
                name: 'email',
                leadingIcon: AppIcons.mail,
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                placeholder: 'you@example.com',
                maxLength: 320,
                validator: AuthValidators.email,
                autofillHints: const [AutofillHints.email],
                enabled: !state.isLoading && !uploading,
                onChanged: (_) => setState(() {}),
              ),
              AuthField(
                modern: true,
                label: 'Phone Number',
                name: 'phone',
                leadingIcon: AppIcons.phone,
                controller: _phone,
                keyboardType: TextInputType.phone,
                placeholder: '+919876543210',
                maxLength: 16,
                validator: AuthValidators.phone,
                autofillHints: const [AutofillHints.telephoneNumber],
                hint: 'Include your country code, without spaces.',
                enabled: !state.isLoading,
              ),
              if (!_vendor)
                ProfilePhotoPicker(
                  email: _email.text.trim(),
                  enabled: !state.isLoading,
                ),
              const SizedBox(height: 8),
              const AuthEntrySection(
                title: 'Account security',
                icon: AppIcons.lock,
              ),
              _FieldPair(
                wideOnly: true,
                first: AuthField(
                  modern: true,
                  label: 'Password',
                  placeholder: 'Create a password',
                  name: 'password',
                  leadingIcon: AppIcons.lock,
                  controller: _password,
                  password: true,
                  maxLength: 72,
                  validator: AuthValidators.password,
                  autofillHints: const [AutofillHints.newPassword],
                  enabled: !state.isLoading,
                ),
                second: AuthField(
                  modern: true,
                  label: 'Confirm Password',
                  placeholder: 'Re-enter your password',
                  name: 'confirmPassword',
                  leadingIcon: AppIcons.lock,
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.authInvite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.authInviteBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    legal.when(
                      loading: () => const LinearProgressIndicator(
                        semanticsLabel: 'Loading legal document versions',
                      ),
                      error: (e, _) => Column(
                        children: [
                          AuthErrorBox(error: e),
                          TextButton(
                            onPressed: () =>
                                ref.invalidate(legalVersionsProvider),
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
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AuthSubmit(
                modern: true,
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
  const _FieldPair({
    required this.first,
    required this.second,
    this.wideOnly = false,
  });
  final Widget first, second;
  final bool wideOnly;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, bounds) =>
        bounds.maxWidth < (wideOnly ? 440 : 300) ||
            MediaQuery.textScalerOf(context).scale(12) > 18
        ? Column(children: [first, second])
        : Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: first),
              const SizedBox(width: 12),
              Expanded(child: second),
            ],
          ),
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
