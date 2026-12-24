import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/errors/api_exception.dart';
import '../../../../shared/widgets/website_header.dart';
import '../../auth.dart';

class AuthScaffold extends StatelessWidget {
  const AuthScaffold({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        children: [
          const WebsiteHeader(),
          Expanded(
            child: LayoutBuilder(
              builder: (context, bounds) => SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    minHeight:
                        MediaQuery.sizeOf(context).height -
                        MediaQuery.viewInsetsOf(context).bottom,
                  ),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: ClipRect(
                          child: ImageFiltered(
                            imageFilter: ui.ImageFilter.blur(
                              sigmaX: 8,
                              sigmaY: 8,
                            ),
                            child: Image.asset(
                              AppAssets.weddingGarden,
                              fit: BoxFit.cover,
                              excludeFromSemantics: true,
                            ),
                          ),
                        ),
                      ),
                      const Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x2E2D231A), Color(0x472D231A)],
                            ),
                          ),
                        ),
                      ),
                      // Match AuthLayout's min-h-dvh after the header. Scaffold already
                      // resizes for the keyboard, so do not add its inset a second time.
                      Container(
                        constraints: BoxConstraints(
                          minHeight:
                              MediaQuery.sizeOf(context).height -
                              MediaQuery.viewInsetsOf(context).bottom,
                        ),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(14),
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 520),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 17.5,
                            vertical: 22,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.surface.withValues(alpha: .5),
                            borderRadius: AppRadius.auth,
                            border: Border.all(
                              color: Colors.white.withValues(alpha: .7),
                            ),
                            boxShadow: AppShadows.auth,
                          ),
                          child: DefaultTextStyle.merge(
                            style: const TextStyle(
                              color: AppColors.authText,
                              fontSize: 12,
                              height: 1.6,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                child,
                                const SizedBox(height: 14),
                                const Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      AppIcons.shield,
                                      size: 14,
                                      color: AppColors.authText,
                                    ),
                                    SizedBox(width: 5.25),
                                    Flexible(
                                      child: Text(
                                        'Your information is private and protected',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(fontSize: 9),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}

class AuthField extends StatefulWidget {
  const AuthField({
    super.key,
    required this.label,
    required this.name,
    required this.controller,
    this.password = false,
    this.placeholder,
    this.validator,
    this.keyboardType,
    this.autofillHints,
    this.maxLength,
    this.enabled = true,
    this.onChanged,
    this.hint,
    this.modern = false,
    this.leadingIcon,
    this.textInputAction,
    this.onFieldSubmitted,
  });
  final String label, name;
  final TextEditingController controller;
  final bool password, enabled;
  final String? placeholder, hint;
  final String? Function(String?)? validator;
  final TextInputType? keyboardType;
  final List<String>? autofillHints;
  final int? maxLength;
  final ValueChanged<String>? onChanged;
  final bool modern;
  final IconData? leadingIcon;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onFieldSubmitted;
  @override
  State<AuthField> createState() => _AuthFieldState();
}

class _AuthFieldState extends State<AuthField> {
  bool _visible = false;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: widget.modern ? 16 : 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            fontSize: widget.modern ? 12 : 11,
            fontWeight: widget.modern ? FontWeight.w600 : FontWeight.w500,
            color: AppColors.authText,
          ),
        ),
        SizedBox(height: widget.modern ? 7 : 3.5),
        TextFormField(
          key: ValueKey(widget.name),
          controller: widget.controller,
          enabled: widget.enabled,
          onChanged: widget.onChanged,
          validator: widget.validator,
          keyboardType: widget.keyboardType,
          autofillHints: widget.autofillHints,
          maxLength: widget.maxLength,
          textInputAction: widget.textInputAction,
          onFieldSubmitted: widget.onFieldSubmitted,
          obscureText: widget.password && !_visible,
          autocorrect: !widget.password,
          enableSuggestions: !widget.password,
          style: TextStyle(
            fontSize: widget.modern ? 14 : 12,
            height: 1.6,
            color: AppColors.heading,
            fontWeight: FontWeight.w500,
          ),
          decoration: InputDecoration(
            hintText: widget.placeholder,
            counterText: '',
            prefixIcon: widget.leadingIcon == null
                ? null
                : Icon(widget.leadingIcon, size: 18, color: AppColors.authIcon),
            suffixIcon: widget.password
                ? IconButton(
                    tooltip: _visible ? 'Hide password' : 'Show password',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(44, 44),
                      maximumSize: const Size(44, 44),
                    ),
                    onPressed: () => setState(() => _visible = !_visible),
                    icon: Icon(
                      _visible ? AppIcons.eyeOff : AppIcons.eye,
                      size: 17,
                      color: AppColors.authText,
                    ),
                  )
                : null,
          ),
        ),
        if (widget.hint != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              widget.hint!,
              style: const TextStyle(fontSize: 10, color: AppColors.authText),
            ),
          ),
      ],
    ),
  );
}

class AuthSubmit extends StatelessWidget {
  const AuthSubmit({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.enabled = true,
    this.modern = false,
  });
  final String label;
  final VoidCallback onPressed;
  final bool busy, enabled;
  final bool modern;
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: FilledButton(
      onPressed: busy || !enabled ? null : onPressed,
      style: ButtonStyle(
        minimumSize: modern
            ? WidgetStateProperty.all(const Size(44, 52))
            : null,
        shape: modern
            ? WidgetStateProperty.all(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              )
            : null,
        textStyle: WidgetStateProperty.all(
          TextStyle(
            fontFamily: AppTypography.sans,
            fontSize: modern ? 14 : 12,
            height: 1.6,
            fontWeight: modern ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.disabled)
              ? AppColors.primary.withValues(alpha: .55)
              : AppColors.primary,
        ),
        foregroundColor: WidgetStateProperty.all(Colors.white),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10.5,
        children: [
          if (busy)
            const SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                strokeWidth: 1.5,
                color: Colors.white,
              ),
            ),
          Text(busy ? 'Please wait…' : label),
          if (!busy) const Icon(AppIcons.forward, size: 17),
        ],
      ),
    ),
  );
}

class AuthErrorBox extends StatelessWidget {
  const AuthErrorBox({super.key, this.error, this.message});
  final Object? error;
  final String? message;
  @override
  Widget build(BuildContext context) {
    final value =
        message ??
        (error is AuthFailure
            ? (error as AuthFailure).message
            : error is ApiException
            ? (error as ApiException).message
            : error == null
            ? ''
            : 'Unable to complete the request. Please try again.');
    if (value.isEmpty) return const SizedBox.shrink();
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 17.5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.errorSurface,
          border: Border.all(color: AppColors.errorBorder),
          borderRadius: AppRadius.control,
        ),
        child: Text(
          value,
          style: const TextStyle(fontSize: 12, color: AppColors.error),
        ),
      ),
    );
  }
}

class AuthIntro extends StatelessWidget {
  const AuthIntro(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 7, bottom: 14),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        height: 1.8,
        color: AppColors.authText,
      ),
    ),
  );
}

class AuthTitle extends StatelessWidget {
  const AuthTitle(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: AppTypography.display.copyWith(
      fontSize: 28,
      color: AppColors.heading,
    ),
  );
}

class AuthEyebrow extends StatelessWidget {
  const AuthEyebrow(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 9,
        letterSpacing: 2,
        fontWeight: FontWeight.w600,
        color: AppColors.authLink,
      ),
    ),
  );
}

class PasswordGuidance extends StatelessWidget {
  const PasswordGuidance({super.key});
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.only(bottom: 12),
    child: Text(
      'Use 8–72 characters with uppercase and lowercase letters, a number and a special character.',
      style: TextStyle(fontSize: 10, height: 1.7, color: AppColors.authText),
    ),
  );
}

class AuthBackLink extends StatelessWidget {
  const AuthBackLink({
    super.key,
    this.label = 'Back to sign in',
    this.path = '/auth/login',
  });
  final String label, path;
  @override
  Widget build(BuildContext context) => TextButton.icon(
    onPressed: () => context.go(path),
    icon: const Icon(AppIcons.back, size: 15),
    label: Text(label, style: const TextStyle(fontSize: 12)),
  );
}
