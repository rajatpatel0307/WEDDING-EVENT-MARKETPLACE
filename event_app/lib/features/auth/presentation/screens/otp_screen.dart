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
import '../widgets/auth_entry_scaffold.dart';
import '../widgets/auth_recovery_steps.dart';

class OtpScreen extends ConsumerStatefulWidget {
  const OtpScreen({super.key, this.reset = false, this.vendor = false});
  final bool reset, vendor;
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
      context.go(
        widget.vendor ? '/vendor/reset-password' : '/auth/reset-password',
      );
    } else {
      if (result.user == null) {
        setState(
          () => _localError = 'Unable to restore your account. Please sign in.',
        );
        return;
      }
      ref.read(authSessionProvider.notifier).adopt(result.user);
      ref.read(authFlowProvider.notifier).clear();
      if (result.user!.role == 'Admin') {
        context.go('/admin');
        return;
      }
      showAppSnackbar(context, result.message);
      context.go(switch (result.user!.role) {
        'Customer' => '/home',
        'Vendor' => '/vendor',
        _ => '/account',
      });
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
    return AuthEntryScaffold(
      icon: AppIcons.mailCheck,
      eyebrow: 'ONE SMALL STEP',
      title: widget.reset ? 'Verify OTP' : 'Check your inbox.',
      subtitle: 'Enter the six-digit code sent to your registered email.',
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.reset) const AuthRecoverySteps(step: 2),
              AuthErrorBox(
                error: state.error ?? resend.error,
                message: _localError,
              ),
              AuthField(
                modern: true,
                leadingIcon: AppIcons.mail,
                label: widget.reset
                    ? 'Registered email or phone'
                    : 'Email address',
                name: 'identifier',
                controller: _identifier,
                placeholder: widget.reset
                    ? 'Email or phone number'
                    : 'you@example.com',
                keyboardType: widget.reset
                    ? TextInputType.text
                    : TextInputType.emailAddress,
                maxLength: 320,
                validator: widget.reset
                    ? AuthValidators.identifier
                    : AuthValidators.email,
                textInputAction: TextInputAction.next,
                onChanged: (_) => setState(() {}),
                enabled: !busy,
              ),
              const SizedBox(height: 4),
              const Text(
                'Verification code',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.authText,
                ),
              ),
              const SizedBox(height: 10),
              LayoutBuilder(
                builder: (context, bounds) {
                  final columns =
                      MediaQuery.textScalerOf(context).scale(12) > 18 ? 3 : 6;
                  final width = (bounds.maxWidth - 8 * (columns - 1)) / columns;
                  return Wrap(
                    spacing: 8,
                    runSpacing: 10,
                    children: [
                      for (var i = 0; i < 6; i++)
                        SizedBox(width: width, child: _digit(i, busy)),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              const Text(
                'Your code expires in 10 minutes. You can paste all six digits into the first box.',
                style: TextStyle(
                  fontSize: 10,
                  height: 1.6,
                  color: AppColors.muted,
                ),
              ),
              const SizedBox(height: 20),
              AuthSubmit(
                modern: true,
                label: 'Verify code',
                busy: state.isLoading,
                enabled: !resend.isLoading && _code.length == 6,
                onPressed: _submit,
              ),
              const SizedBox(height: 14),
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Didn’t receive a code?',
                      style: TextStyle(fontSize: 11, color: AppColors.muted),
                    ),
                    TextButton(
                      onPressed:
                          _seconds > 0 || busy || _identifier.text.isEmpty
                          ? null
                          : _resend,
                      child: Text(
                        resend.isLoading
                            ? 'Sending…'
                            : _seconds > 0
                            ? 'Resend in ${_seconds}s'
                            : 'Resend code',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color:
                              _seconds > 0 || busy || _identifier.text.isEmpty
                              ? AppColors.muted
                              : AppColors.authLink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Center(
                child: AuthBackLink(
                  label: widget.reset
                      ? 'Change email / phone'
                      : 'Back to sign in',
                  path: widget.vendor
                      ? '/vendor/forgot-password'
                      : widget.reset
                      ? '/auth/forgot-password'
                      : '/auth/login',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _digit(int index, bool busy) => Focus(
    onKeyEvent: (node, event) {
      if (event is KeyDownEvent) {
        if (event.logicalKey == LogicalKeyboardKey.backspace &&
            _digits[index].text.isEmpty &&
            index > 0) {
          _focus[index - 1].requestFocus();
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowLeft && index > 0) {
          _focus[index - 1].requestFocus();
          return KeyEventResult.handled;
        }
        if (event.logicalKey == LogicalKeyboardKey.arrowRight && index < 5) {
          _focus[index + 1].requestFocus();
          return KeyEventResult.handled;
        }
      }
      return KeyEventResult.ignored;
    },
    child: Semantics(
      label: 'Digit ${index + 1} of 6',
      child: TextField(
        key: ValueKey('otp-$index'),
        controller: _digits[index],
        focusNode: _focus[index],
        enabled: !busy,
        keyboardType: TextInputType.number,
        textAlign: TextAlign.center,
        textInputAction: index == 5
            ? TextInputAction.done
            : TextInputAction.next,
        autofillHints: index == 0 ? const [AutofillHints.oneTimeCode] : null,
        autocorrect: false,
        enableSuggestions: false,
        enableIMEPersonalizedLearning: false,
        cursorColor: AppColors.primary,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(6 - index),
        ],
        onChanged: (value) => _fill(value, index),
        onSubmitted: (_) {
          if (busy) return;
          if (index == 5) {
            _submit();
          } else {
            _focus[index + 1].requestFocus();
          }
        },
        style: const TextStyle(
          fontSize: 24,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: AppColors.primary,
        ),
        decoration: InputDecoration(
          filled: true,
          fillColor: _digits[index].text.isEmpty
              ? AppColors.authIconSurface
              : AppColors.authRoleSelected,
          constraints: const BoxConstraints(minHeight: 56),
          hintText: '–',
          hintStyle: const TextStyle(fontSize: 18, color: AppColors.otpBorder),
          contentPadding: const EdgeInsets.symmetric(
            vertical: 14,
            horizontal: 0,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.otpBorder),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.6),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.fieldBorder),
          ),
        ),
      ),
    ),
  );
}
