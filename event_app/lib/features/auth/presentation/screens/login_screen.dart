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

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key, this.redirect = '/home'});
  final String redirect;
  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _identifier = TextEditingController(),
      _password = TextEditingController();
  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final result = await ref
        .read(authFormProvider('login').notifier)
        .submit(
          (repo, cancel) =>
              repo.login(_identifier.text, _password.text, cancel),
        );
    if (!mounted || result == null) return;
    if (result.user == null) return;
    _password.clear();
    ref.read(authFlowProvider.notifier).clear();
    ref.read(authSessionProvider.notifier).adopt(result.user);
    if (result.user!.role == 'Admin') {
      context.go('/admin');
      return;
    }
    showAppSnackbar(context, 'Welcome back to MarryNest.');
    context.go(
      result.user!.role == 'Customer'
          ? widget.redirect
          : result.user!.role == 'Vendor'
          ? '/vendor'
          : '/account',
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authFormProvider('login'));
    final error = state.error;
    return AuthEntryScaffold(
      eyebrow: 'WELCOME TO MARRYNEST',
      title: 'Welcome back.',
      subtitle: 'Sign in to bring your celebration to life.',
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AuthErrorBox(error: error),
              if (error is AuthFailure && error.code == 'EMAIL_UNVERIFIED')
                TextButton(
                  onPressed: () {
                    ref
                        .read(authFlowProvider.notifier)
                        .identify(_identifier.text);
                    context.push('/auth/verify-email');
                  },
                  child: const Text('Verify your email →'),
                ),
              AuthField(
                modern: true,
                leadingIcon: AppIcons.mail,
                label: 'Email or phone number',
                name: 'identifier',
                controller: _identifier,
                placeholder: 'you@example.com',
                maxLength: 320,
                validator: AuthValidators.identifier,
                autofillHints: const [AutofillHints.username],
                textInputAction: TextInputAction.next,
                enabled: !state.isLoading,
              ),
              AuthField(
                modern: true,
                leadingIcon: AppIcons.lock,
                label: 'Password',
                name: 'password',
                controller: _password,
                password: true,
                placeholder: 'Enter your password',
                maxLength: 72,
                validator: AuthValidators.loginPassword,
                autofillHints: const [AutofillHints.password],
                textInputAction: TextInputAction.done,
                onFieldSubmitted: state.isLoading ? null : (_) => _submit(),
                enabled: !state.isLoading,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.push('/auth/forgot-password'),
                  child: const Text(
                    'Forgot password?',
                    style: TextStyle(fontSize: 12, color: AppColors.authLink),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              AuthSubmit(
                modern: true,
                label: 'Sign in',
                busy: state.isLoading,
                onPressed: _submit,
              ),
              const SizedBox(height: 22),
              const Row(
                children: [
                  Expanded(child: Divider(color: AppColors.rule)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'New to MarryNest?',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                  ),
                  Expanded(child: Divider(color: AppColors.rule)),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () => context.push('/auth/signup'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(44, 50),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    side: const BorderSide(color: AppColors.linkBorder),
                  ),
                  child: const Text(
                    'Create an account ↗',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Tooltip(
                message: 'Join as a vendor',
                child: OutlinedButton(
                  onPressed: () => context.push('/auth/signup?role=vendor'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.all(13),
                    backgroundColor: AppColors.authInvite,
                    side: const BorderSide(color: AppColors.authInviteBorder),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Row(
                    children: [
                      Icon(AppIcons.store, size: 22, color: AppColors.authIcon),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Make beautiful celebrations your business.',
                              style: TextStyle(
                                fontSize: 11,
                                height: 1.5,
                                fontWeight: FontWeight.w600,
                                color: AppColors.authInviteHeading,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Join MarryNest as a vendor.',
                              style: TextStyle(
                                fontSize: 10,
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: 8),
                      Icon(AppIcons.arrow, size: 18, color: AppColors.authLink),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
