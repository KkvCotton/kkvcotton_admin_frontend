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

class ResetPasswordView extends ConsumerStatefulWidget {
  final String? initialToken;

  const ResetPasswordView({super.key, this.initialToken});

  @override
  ConsumerState<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends ConsumerState<ResetPasswordView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tokenController;
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _obscureNewPassword = true;
  bool _obscureConfirmPassword = true;
  bool _isSuccess = false;

  @override
  void initState() {
    super.initState();
    _tokenController = TextEditingController(text: widget.initialToken);
  }

  @override
  void dispose() {
    _tokenController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleReset() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await ref.read(authNotifierProvider.notifier).resetPassword(
          token: _tokenController.text.trim(),
          newPassword: _newPasswordController.text,
          confirmPassword: _confirmPasswordController.text,
        );

    if (success && mounted) {
      setState(() {
        _isSuccess = true;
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
                child: _isSuccess
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: AppColors.successLight,
                              shape: BoxShape.circle,
                              border: Border.all(color: AppColors.successBorder),
                            ),
                            child: const Icon(Icons.check, size: 36, color: AppColors.success),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Password Reset Complete',
                            style: AppTypography.headlineSmall,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Your administrator password has been updated securely. You may now sign in with your new credentials.',
                            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: AppSpacing.xl),
                          AppButton(
                            text: 'Proceed to Sign In',
                            onPressed: () => context.go('/admin/login'),
                            height: 44,
                          ),
                        ],
                      )
                    : Form(
                        key: _formKey,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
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
                              'Reset Password',
                              style: AppTypography.displaySmall.copyWith(color: AppColors.deepCharcoal),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              'Enter your reset security token and choose a strong new password.',
                              style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: AppSpacing.xl),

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
                              label: 'Reset Token',
                              hint: 'Paste the security reset token',
                              controller: _tokenController,
                              prefixIcon: const Icon(Icons.vpn_key_outlined, size: 20),
                              validator: (val) => FormValidators.required(val, 'Reset token is required'),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            AppTextField(
                              label: 'New Password',
                              hint: 'Minimum 6 characters',
                              controller: _newPasswordController,
                              obscureText: _obscureNewPassword,
                              prefixIcon: const Icon(Icons.lock_outline, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureNewPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  size: 20,
                                ),
                                onPressed: () => setState(() => _obscureNewPassword = !_obscureNewPassword),
                              ),
                              validator: (val) => FormValidators.password(val, minLength: 6),
                            ),
                            const SizedBox(height: AppSpacing.md),

                            AppTextField(
                              label: 'Confirm New Password',
                              hint: 'Re-enter your new password',
                              controller: _confirmPasswordController,
                              obscureText: _obscureConfirmPassword,
                              prefixIcon: const Icon(Icons.lock_outline, size: 20),
                              suffixIcon: IconButton(
                                icon: Icon(
                                  _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                  size: 20,
                                ),
                                onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                              ),
                              validator: (val) => FormValidators.confirmPassword(val, _newPasswordController.text),
                            ),
                            const SizedBox(height: AppSpacing.lg),

                            AppButton(
                              text: 'Confirm & Reset Password',
                              onPressed: _handleReset,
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
