import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

import '../providers/customer_auth_provider.dart';
import 'customer_auth_shell.dart';

class CustomerLoginView extends ConsumerStatefulWidget {
  const CustomerLoginView({super.key});

  @override
  ConsumerState<CustomerLoginView> createState() => _CustomerLoginViewState();
}

class _CustomerLoginViewState extends ConsumerState<CustomerLoginView> {
  final _formKey = GlobalKey<FormState>();
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _keepSignedIn = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(customerAuthProvider.notifier).clearError();
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  String? _validateIdentifier(String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) {
      return 'Email or mobile number is required';
    }
    if (v.contains('@')) {
      final emailRegex = RegExp(r'^[\w\-.]+@([\w\-]+\.)+[\w\-]{2,4}$');
      if (!emailRegex.hasMatch(v)) {
        return 'Enter a valid email address';
      }
      return null;
    }
    final digits = v.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 10) {
      return 'Enter a valid email or 10-digit mobile number';
    }
    return null;
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await ref
        .read(customerAuthProvider.notifier)
        .login(_identifierController.text.trim(), _passwordController.text);

    if (success && mounted) {
      final redirect = GoRouterState.of(context)
          .uri
          .queryParameters['redirect'];
      if (redirect != null && redirect.isNotEmpty) {
        context.go(redirect);
      } else {
        context.go('/');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(customerAuthProvider);
    final redirect = GoRouterState.of(context).uri.queryParameters['redirect'];

    return CustomerAuthShell(
      heroAsset: 'assets/images/auth_loom_hero.jpg',
      heroEyebrow: 'WELCOME BACK',
      heroTitle: 'Pure natural weaves, crafted for everyday calm.',
      heroSubtitle: 'Sign in to view your active shipments, saved cotton pieces, and verified batch passports.',
      backLabel: 'Back to Store',
      onBack: () => context.go('/'),
      topRightLabel: 'Customer Sign In',
      title: 'Sign in to KKV Cotton',
      subtitleWidget: Text(
        'Enter your email or mobile number to access your account.',
        style: AppTypography.bodyMedium.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
      errorMessage: auth.errorMessage,
      formContent: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'Email or Mobile',
              hint: 'ananya.krishnan@kkvmail.in',
              controller: _identifierController,
              keyboardType: TextInputType.emailAddress,
              validator: _validateIdentifier,
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Password',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                InkWell(
                  onTap: () {
                    final prefill = _identifierController.text.trim();
                    context.go(
                      prefill.isNotEmpty
                          ? '/forgot-password?identifier=${Uri.encodeComponent(prefill)}'
                          : '/forgot-password',
                    );
                  },
                  borderRadius: AppSpacing.roundedSm,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 2,
                      vertical: 2,
                    ),
                    child: Text(
                      'Forgot password?',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            AppTextField(
              hint: 'Enter your password',
              controller: _passwordController,
              obscureText: _obscurePassword,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
                onPressed: () =>
                    setState(() => _obscurePassword = !_obscurePassword),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'Password is required';
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.md),
            CustomerAuthCheckboxRow(
              value: _keepSignedIn,
              onChanged: (val) => setState(() => _keepSignedIn = val),
              label: Text(
                'Keep me signed in on this device',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              text: 'Sign In',
              variant: AppButtonVariant.primary,
              width: double.infinity,
              height: 46,
              isLoading: auth.isLoading,
              onPressed: _submit,
            ),
            CustomerAuthFooterPrompt(
              prompt: 'New to KKV Cotton?',
              actionText: 'Create Account',
              onTap: () => context.go(
                redirect != null && redirect.isNotEmpty
                    ? '/register?redirect=${Uri.encodeComponent(redirect)}'
                    : '/register',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
