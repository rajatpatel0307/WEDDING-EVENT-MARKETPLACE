import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

class AuthRecoverySteps extends StatelessWidget {
  const AuthRecoverySteps({super.key, required this.step});

  final int step;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final entry in const {
          1: 'Account',
          2: 'Verify',
          3: 'Password',
        }.entries)
          Expanded(
            child: Semantics(
              label: 'Step ${entry.key} of 3: ${entry.value}',
              selected: step == entry.key,
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: step == entry.key
                            ? AppColors.primary
                            : step > entry.key
                            ? AppColors.authRoleSelected
                            : AppColors.background,
                        border: Border.all(
                          color: step >= entry.key
                              ? AppColors.primary
                              : AppColors.fieldBorder,
                        ),
                      ),
                      child: step > entry.key
                          ? const Icon(
                              AppIcons.check,
                              size: 14,
                              color: AppColors.primary,
                            )
                          : Text(
                              '${entry.key}',
                              style: TextStyle(
                                fontSize: 11,
                                height: 1,
                                fontWeight: FontWeight.w600,
                                color: step == entry.key
                                    ? AppColors.surface
                                    : AppColors.muted,
                              ),
                            ),
                    ),
                    const SizedBox(height: 7),
                    Text(
                      entry.value,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 10,
                        height: 1.4,
                        fontWeight: step == entry.key
                            ? FontWeight.w600
                            : FontWeight.w400,
                        color: step == entry.key
                            ? AppColors.heading
                            : AppColors.muted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    ),
  );
}
