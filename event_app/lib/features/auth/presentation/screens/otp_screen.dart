import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../design_system/components/ui_components.dart';
import '../../auth.dart';
import '../viewmodels/auth_form_view_model.dart';
import '../viewmodels/session_controller.dart';
import '../widgets/auth_components.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, this.reset = false});
  final bool reset;
  @override
  ConsumerState<OtpScreen> createState() => _OtpScreenState();
}

class _OtpScreenState extends ConsumerState<OtpScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _identifier;
  final _digits = List.generate(6, (_) => TextEditingController());
  final _focus = List.generate(6, (_) => FocusNode());
  Timer? _timer;
  int _seconds = 60;
  String? _localError;
  String get _key => widget.reset ? 'otp-reset' : 'otp-email';
  String get _code => _digits.map((c) => c.text).join();
  @override
  void initState() {
    super.initState();
    _identifier = TextEditingController(
      text: ref.read(authFlowProvider).identifier,
    );
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _seconds > 0) setState(() => _seconds--);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _identifier.dispose();
    for (final c in _digits) {
      c.dispose();
    }
    for (final f in _focus) {
      f.dispose();
    }
    super.dispose();
  }

  void _fill(String value, int index) {
    final clean = value.replaceAll(RegExp(r'\D'), '');
    for (var i = 0; i < clean.length && index + i < 6; i++) {
      _digits[index + i].text = clean[i];
    }
    if (clean.isEmpty) _digits[index].clear();
    if (clean.isNotEmpty) {
      _focus[(index + clean.length).clamp(0, 5)].requestFocus();
    }
    setState(() => _localError = null);
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (AuthValidators.code(_code) != null) {
      setState(() => _localError = 'Enter all six digits.');
      return;
    }
    ref.invalidate(authFormProvider('resend-$_key'));
    final result = await ref
        .read(authFormProvider(_key).notifier)
        .submit(
          (repo, cancel) => widget.reset
              ? repo.verifyReset(_identifier.text, _code, cancel)
              : repo.verifyEmail(_identifier.text, _code, cancel),
        );
    if (!mounted || result == null) return;
    for (final digit in _digits) {
      digit.clear();
    }
    if (widget.reset) {
      if (result.resetToken?.isNotEmpty != true) {
        setState(
          () => _localError = 'Unable to verify this code. Please try again.',
        );
        return;
      }
      ref.read(authFlowProvider.notifier).authorizeReset(result.resetToken!);
      context.go('/auth/reset-password');
    } else {
      if (result.user == null) {
        setState(
          () => _localError = 'Unable to restore your account. Please sign in.',
        );
        return;
      }
      ref.read(authSessionProvider.notifier).adopt(result.user);
      ref.read(authFlowProvider.notifier).clear();
      showAppSnackbar(context, result.message);
      context.go(result.user!.role == 'Customer' ? '/home' : '/account');
    }
  }

  Future<void> _resend() async {
    if (!_form.currentState!.validate()) return;
    ref.invalidate(authFormProvider(_key));
    final result = await ref
        .read(authFormProvider('resend-$_key').notifier)
        .submit(
          (repo, cancel) => widget.reset
              ? repo.forgotPassword(_identifier.text, cancel)
              : repo.resendEmail(_identifier.text, cancel),
        );
    if (!mounted || result == null) return;
    setState(() => _seconds = 60);
    showAppSnackbar(context, result.message);
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(authFormProvider(_key)),
        resend = ref.watch(authFormProvider('resend-$_key'));
    final busy = state.isLoading || resend.isLoading;
    return AuthScaffold(
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 48,
              height: 48,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: AppColors.authIconSurface,
                border: Border.all(color: AppColors.authIconBorder),
                borderRadius: AppRadius.authIcon,
              ),
              child: const Icon(
                AppIcons.mailCheck,
                size: 24,
                color: AppColors.authIcon,
              ),
            ),
            const AuthEyebrow('ONE SMALL STEP'),
            AuthTitle(widget.reset ? 'Verify OTP' : 'Check your inbox.'),
            const AuthIntro(
              'Enter the six-digit code sent to your registered email. Your code expires in 10 minutes.',
            ),
            AuthErrorBox(
              error: state.error ?? resend.error,
              message: _localError,
            ),
            AuthField(
              label: widget.reset
                  ? 'Registered email or phone'
                  : 'Email address',
              name: 'identifier',
              controller: _identifier,
              keyboardType: widget.reset
                  ? TextInputType.text
                  : TextInputType.emailAddress,
              maxLength: 320,
              validator: widget.reset
                  ? AuthValidators.identifier
                  : AuthValidators.email,
              enabled: !busy,
            ),
            const SizedBox(height: 7),
            const Text(
              'Verification code',
              style: TextStyle(fontSize: 11, color: AppColors.authText),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                for (var i = 0; i < 6; i++)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i < 5 ? 6 : 0),
                      child: Focus(
                        onKeyEvent: (node, event) {
                          if (event is KeyDownEvent) {
                            if (event.logicalKey ==
                                    LogicalKeyboardKey.backspace &&
                                _digits[i].text.isEmpty &&
                                i > 0) {
                              _focus[i - 1].requestFocus();
                              return KeyEventResult.handled;
                            }
                            if (event.logicalKey ==
                                    LogicalKeyboardKey.arrowLeft &&
                                i > 0) {
                              _focus[i - 1].requestFocus();
                              return KeyEventResult.handled;
                            }
                            if (event.logicalKey ==
                                    LogicalKeyboardKey.arrowRight &&
                                i < 5) {
                              _focus[i + 1].requestFocus();
                              return KeyEventResult.handled;
                            }
                          }
                          return KeyEventResult.ignored;
                        },
                        child: Semantics(
                          label: 'Digit ${i + 1}',
                          child: TextField(
                            key: ValueKey('otp-$i'),
                            controller: _digits[i],
                            focusNode: _focus[i],
                            enabled: !busy,
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            autofillHints: i == 0
                                ? const [AutofillHints.oneTimeCode]
                                : null,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                              LengthLimitingTextInputFormatter(6 - i),
                            ],
                            onChanged: (value) => _fill(value, i),
                            style: const TextStyle(
                              fontSize: 20,
                              color: AppColors.primary,
                            ),
                            decoration: const InputDecoration(
                              fillColor: AppColors.otpSurface,
                              contentPadding: EdgeInsets.symmetric(
                                vertical: 10,
                                horizontal: 0,
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: AppRadius.otp,
                                borderSide: BorderSide(
                                  color: AppColors.otpBorder,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            AuthSubmit(
              label: 'Verify code',
              busy: state.isLoading,
              enabled: !resend.isLoading && _code.length == 6,
              onPressed: _submit,
            ),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                const Text(
                  'Didn’t receive a code?',
                  style: TextStyle(fontSize: 11),
                ),
                TextButton(
                  onPressed: _seconds > 0 || busy || _identifier.text.isEmpty
                      ? null
                      : _resend,
                  child: Text(
                    resend.isLoading
                        ? 'Sending…'
                        : _seconds > 0
                        ? 'Resend in ${_seconds}s'
                        : 'Resend code',
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.authLink,
                    ),
                  ),
                ),
              ],
            ),
            AuthBackLink(
              label: widget.reset ? 'Change email / phone' : 'Back to sign in',
              path: widget.reset ? '/auth/forgot-password' : '/auth/login',
            ),
          ],
        ),
      ),
    );
  }
}
