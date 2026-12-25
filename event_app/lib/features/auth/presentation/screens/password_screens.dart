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
import '../widgets/auth_recovery_steps.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, this.vendor = false});
  final bool vendor;
  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  @override
  void dispose() {
    _identifier.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final result = await ref
        .read(authFormProvider('forgot').notifier)
        .submit(
          (repo, cancel) => repo.forgotPassword(_identifier.text, cancel),
        );
    if (!mounted || result == null) return;
    ref.read(authFlowProvider.notifier).identify(_identifier.text);
    showAppSnackbar(context, result.message);
    context.go(
      widget.vendor ? '/vendor/verify-reset-otp' : '/auth/verify-reset-otp',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authFormProvider('forgot'));
    return AuthEntryScaffold(
      icon: AppIcons.key,
      eyebrow: 'RECOVER YOUR ACCOUNT',
      title: 'Forgot Password?',
      subtitle: 'Enter your registered email or phone number and we’ll send you a verification code.',
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AuthRecoverySteps(step: 1),
            AuthErrorBox(error: state.error),
            AuthField(
              modern: true,
              label: 'Email / Phone',
              name: 'identifier',
              leadingIcon: AppIcons.mail,
              textInputAction: TextInputAction.done,
              onFieldSubmitted: state.isLoading ? null : (_) => _submit(),
              controller: _identifier,
              placeholder: 'Email or phone number',
              hint: 'For phone numbers, include the country code.',
              maxLength: 320,
              validator: AuthValidators.identifier,
              autofillHints: const [AutofillHints.username],
              enabled: !state.isLoading,
            ),
            AuthSubmit(
              modern: true,
              label: 'Send OTP',
              busy: state.isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: 14),
            Center(child: _backLink(widget.vendor)),
          ],
        ),
      ),
    );
  }
}

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key, this.vendor = false});
  final bool vendor;
  @override
  ConsumerState<ResetPasswordScreen> createState() =>
      _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends ConsumerState<ResetPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController(), _confirm = TextEditingController();
  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final token = ref.read(authFlowProvider).resetToken;
    if (token.isEmpty) {
      context.go(
        widget.vendor ? '/vendor/forgot-password' : '/auth/forgot-password',
      );
      return;
    }
    final result = await ref
        .read(authFormProvider('reset').notifier)
        .submit(
          (repo, cancel) =>
              repo.resetPassword(token, _password.text, _confirm.text, cancel),
        );
    if (!mounted || result == null) return;
    _password.clear();
    _confirm.clear();
    ref.read(authFlowProvider.notifier).clear();
    ref.read(authSessionProvider.notifier).adopt(null);
    showAppSnackbar(context, result.message);
    context.go('/auth/login');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authFormProvider('reset'));
    return AuthEntryScaffold(
      icon: AppIcons.lock,
      eyebrow: 'CREATE A NEW PASSWORD',
      title: 'A fresh start.',
      subtitle: 'Choose a strong password to keep your account protected.',
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const AuthRecoverySteps(step: 3),
            AuthErrorBox(error: state.error),
            AuthField(
              modern: true,
              label: 'New Password',
              name: 'password',
              leadingIcon: AppIcons.lock,
              placeholder: 'Create a new password',
              textInputAction: TextInputAction.next,
              controller: _password,
              password: true,
              maxLength: 72,
              validator: AuthValidators.password,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !state.isLoading,
            ),
            const PasswordGuidance(),
            AuthField(
              modern: true,
              label: 'Confirm Password',
              name: 'confirmPassword',
              leadingIcon: AppIcons.lock,
              placeholder: 'Re-enter your new password',
              textInputAction: TextInputAction.done,
              onFieldSubmitted: state.isLoading ? null : (_) => _submit(),
              controller: _confirm,
              password: true,
              maxLength: 72,
              validator: (value) => value != _password.text
                  ? 'Passwords do not match.'
                  : AuthValidators.password(value),
              autofillHints: const [AutofillHints.newPassword],
              enabled: !state.isLoading,
            ),
            AuthSubmit(
              modern: true,
              label: 'Reset Password',
              busy: state.isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: 14),
            Center(child: _backLink(widget.vendor)),
          ],
        ),
      ),
    );
  }
}

Widget _backLink(bool vendor) => vendor
    ? const AuthBackLink(label: 'Back to settings', path: '/vendor/settings')
    : const AuthBackLink();
