import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';

class ForgotPasswordView extends ConsumerStatefulWidget {
  const ForgotPasswordView({super.key});

  @override
  ConsumerState<ForgotPasswordView> createState() => _ForgotPasswordViewState();
}

class _ForgotPasswordViewState extends ConsumerState<ForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  String? _dispatchedToken;
  String? _successMessage;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final tokenOrMessage = await ref.read(authNotifierProvider.notifier).forgotPassword(
          _emailController.text.trim(),
        );

    if (tokenOrMessage != null && mounted) {
      setState(() {
        _successMessage = 'Password reset instructions have been generated.';
        _dispatchedToken = tokenOrMessage;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);

    return Scaffold(
      backgroundColor: AppColors.cottonWhite,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: AppSpacing.roundedXl,
                side: const BorderSide(color: AppColors.border, width: 1),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xl,
                  vertical: AppSpacing.xxl,
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Back to login
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: () => context.go('/admin/login'),
                          icon: const Icon(Icons.arrow_back, size: 16),
                          label: const Text('Back to Login'),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        'Forgot Password',
                        style: AppTypography.displaySmall.copyWith(color: AppColors.deepCharcoal),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        'Enter your registered admin email address. We will generate a secure recovery token to reset your password.',
                        style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: AppSpacing.xl),

                      if (_successMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.successLight,
                            borderRadius: AppSpacing.roundedMd,
                            border: Border.all(color: AppColors.successBorder, width: 1),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.check_circle_outline, color: AppColors.success, size: 20),
                                  const SizedBox(width: AppSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      _successMessage!,
                                      style: AppTypography.bodySmall.copyWith(
                                        color: AppColors.success,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              if (_dispatchedToken != null && _dispatchedToken!.isNotEmpty) ...[
                                const SizedBox(height: AppSpacing.sm),
                                Text(
                                  'Security Reset Token:',
                                  style: AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
                                ),
                                const SizedBox(height: 2),
                                SelectableText(
                                  _dispatchedToken!,
                                  style: AppTypography.labelMedium.copyWith(
                                    color: AppColors.deepCharcoal,
                                    fontFamily: 'monospace',
                                  ),
                                ),
                                const SizedBox(height: AppSpacing.md),
                                AppButton(
                                  text: 'Proceed to Reset Password',
                                  variant: AppButtonVariant.secondary,
                                  onPressed: () => context.go('/admin/reset-password?token=$_dispatchedToken'),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],

                      if (authState.errorMessage != null) ...[
                        Container(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          decoration: BoxDecoration(
                            color: AppColors.errorLight,
                            borderRadius: AppSpacing.roundedMd,
                            border: Border.all(color: AppColors.errorBorder, width: 1),
                          ),
                          child: Text(
                            authState.errorMessage!,
                            style: AppTypography.bodySmall.copyWith(color: AppColors.error),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],

                      AppTextField(
                        label: 'Admin Email',
                        hint: 'e.g. admin@kkvcotton.com',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        prefixIcon: const Icon(Icons.email_outlined, size: 20),
                        validator: FormValidators.email,
                      ),
                      const SizedBox(height: AppSpacing.lg),

                      AppButton(
                        text: 'Send Password Reset Token',
                        onPressed: _handleSubmit,
                        isLoading: authState.isLoading,
                        height: 44,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
