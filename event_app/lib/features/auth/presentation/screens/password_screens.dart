import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../auth.dart';
import '../viewmodels/auth_form_view_model.dart';
import '../viewmodels/session_controller.dart';
import '../widgets/auth_components.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});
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
    context.go('/auth/verify-reset-otp');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authFormProvider('forgot'));
    return AuthScaffold(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _FormIcon(AppIcons.key),
            const AuthTitle('Forgot Password?'),
            const AuthIntro(
              'Enter your registered email or phone number and we’ll send you a verification code.',
            ),
            AuthErrorBox(error: state.error),
            AuthField(
              label: 'Email / Phone',
              name: 'identifier',
              controller: _identifier,
              placeholder: 'Email or phone with country code',
              maxLength: 320,
              validator: AuthValidators.identifier,
              autofillHints: const [AutofillHints.username],
              enabled: !state.isLoading,
            ),
            AuthSubmit(
              label: 'Send OTP',
              busy: state.isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: 14),
            const AuthBackLink(),
          ],
        ),
      ),
    );
  }
}

class ResetPasswordScreen extends ConsumerStatefulWidget {
  const ResetPasswordScreen({super.key});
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
      context.go('/auth/forgot-password');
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
    return AuthScaffold(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const _FormIcon(AppIcons.lock),
            const AuthTitle('A fresh start.'),
            const AuthIntro(
              'Choose a strong password to keep your account protected.',
            ),
            AuthErrorBox(error: state.error),
            AuthField(
              label: 'New Password',
              name: 'password',
              controller: _password,
              password: true,
              maxLength: 72,
              validator: AuthValidators.password,
              autofillHints: const [AutofillHints.newPassword],
              enabled: !state.isLoading,
            ),
            const PasswordGuidance(),
            AuthField(
              label: 'Confirm Password',
              name: 'confirmPassword',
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
              label: 'Reset Password',
              busy: state.isLoading,
              onPressed: _submit,
            ),
            const SizedBox(height: 14),
            const AuthBackLink(),
          ],
        ),
      ),
    );
  }
}

class _FormIcon extends StatelessWidget {
  const _FormIcon(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 48,
    height: 48,
    margin: const EdgeInsets.only(bottom: 14),
    decoration: BoxDecoration(
      color: AppColors.authIconSurface,
      border: Border.all(color: AppColors.authIconBorder),
      borderRadius: AppRadius.authIcon,
    ),
    child: Icon(icon, size: 23, color: AppColors.authIcon),
  );
}
