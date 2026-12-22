import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../auth.dart';
import '../viewmodels/auth_form_view_model.dart';
import '../viewmodels/session_controller.dart';
import '../widgets/auth_components.dart';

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
    return AuthScaffold(
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AuthEyebrow('WELCOME TO MARRYNEST'),
              const AuthIntro('Sign in to bring your celebration to life.'),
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
                label: 'Email or phone number',
                name: 'identifier',
                controller: _identifier,
                placeholder: 'you@example.com',
                maxLength: 320,
                validator: AuthValidators.identifier,
                autofillHints: const [AutofillHints.username],
                enabled: !state.isLoading,
              ),
              AuthField(
                label: 'Password',
                name: 'password',
                controller: _password,
                password: true,
                placeholder: 'Enter your password',
                maxLength: 72,
                validator: AuthValidators.loginPassword,
                autofillHints: const [AutofillHints.password],
                enabled: !state.isLoading,
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Your private planning space',
                      style: TextStyle(fontSize: 10, color: AppColors.authText),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/auth/forgot-password'),
                    child: const Text(
                      'Forgot password?',
                      style: TextStyle(fontSize: 10, color: AppColors.authLink),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10.5),
              AuthSubmit(
                label: 'Sign in',
                busy: state.isLoading,
                onPressed: _submit,
              ),
              const SizedBox(height: 24),
              const Row(
                children: [
                  Expanded(child: Divider(color: Colors.white)),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'New beginnings await',
                      style: TextStyle(fontSize: 9, color: AppColors.authText),
                    ),
                  ),
                  Expanded(child: Divider(color: Colors.white)),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Flexible(
                    child: Text(
                      'New to MarryNest?',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/auth/signup'),
                    child: const Text(
                      'Create an account ↗',
                      style: TextStyle(fontSize: 11, color: AppColors.authLink),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: AppColors.authInvite,
                  border: Border.all(color: AppColors.authInviteBorder),
                  borderRadius: AppRadius.control,
                ),
                child: Row(
                  children: [
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Make beautiful celebrations your business.',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w500,
                              color: AppColors.authInviteHeading,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Connect with couples looking for someone like you.',
                            style: TextStyle(
                              fontSize: 9,
                              color: AppColors.authText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Join as a vendor',
                      onPressed: () => context.push('/auth/signup?role=vendor'),
                      icon: const Icon(
                        AppIcons.arrow,
                        size: 20,
                        color: AppColors.authLink,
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
}
