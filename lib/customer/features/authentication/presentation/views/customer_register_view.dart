import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

import '../providers/customer_auth_provider.dart';
import 'customer_auth_shell.dart';

class CustomerRegisterView extends ConsumerStatefulWidget {
  const CustomerRegisterView({super.key});

  @override
  ConsumerState<CustomerRegisterView> createState() =>
      _CustomerRegisterViewState();
}

class _CustomerRegisterViewState extends ConsumerState<CustomerRegisterView> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _acceptedTerms = true;
  String? _localError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(customerAuthProvider.notifier).clearError();
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _localError = null);
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (!_acceptedTerms) {
      setState(() {
        _localError = "Please accept KKV Cotton's Terms of Service and Privacy Policy to continue.";
      });
      return;
    }

    final trimmedName = _fullNameController.text.trim();
    final spaceIdx = trimmedName.indexOf(' ');
    final firstName = spaceIdx > 0
        ? trimmedName.substring(0, spaceIdx).trim()
        : trimmedName;
    final lastName = spaceIdx > 0
        ? trimmedName.substring(spaceIdx + 1).trim()
        : '';

    final success = await ref
        .read(customerAuthProvider.notifier)
        .register(
          firstName: firstName,
          lastName: lastName,
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          password: _passwordController.text,
        );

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
      heroAsset: 'assets/images/auth_linen_hero.jpg',
      heroEyebrow: '100% TRACEABLE HANDLOOM',
      heroTitle: 'From Coimbatore organic farms directly to your home.',
      heroSubtitle: 'Join 18,400+ conscious households tracking every weave from raw cotton boll to finished linen.',
      backLabel: 'Back to Store',
      onBack: () => context.go('/'),
      topRightLabel: 'Customer Account',
      title: 'Create your account',
      subtitleWidget: Text(
        'Save your wishlist, track cotton provenance, and manage delivery addresses.',
        style: AppTypography.bodyMedium.copyWith(
          color: AppColors.textSecondary,
        ),
      ),
      errorMessage: _localError ?? auth.errorMessage,
      formContent: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            AppTextField(
              label: 'Full Name',
              hint: 'Ananya Krishnan',
              controller: _fullNameController,
              validator: (v) => FormValidators.required(v, 'Full Name'),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Email Address',
              hint: 'ananya.krishnan@kkvmail.in',
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              validator: FormValidators.email,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Mobile Number',
              hint: '+91 98422 41890',
              controller: _phoneController,
              keyboardType: TextInputType.phone,
              validator: FormValidators.phone,
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Password',
              hint: 'Minimum 8 characters',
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
                if (v.length < 8) {
                  return 'Password must be at least 8 characters';
                }
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.md),
            CustomerAuthCheckboxRow(
              value: _acceptedTerms,
              onChanged: (val) => setState(() => _acceptedTerms = val),
              label: RichText(
                text: TextSpan(
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                  children: [
                    const TextSpan(text: "I agree to KKV Cotton's "),
                    TextSpan(
                      text: 'Terms of Service',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const TextSpan(text: ' and '),
                    TextSpan(
                      text: 'Privacy Policy.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              text: 'Create Account',
              variant: AppButtonVariant.primary,
              width: double.infinity,
              height: 46,
              isLoading: auth.isLoading,
              onPressed: _submit,
            ),
            CustomerAuthFooterPrompt(
              prompt: 'Already have an account?',
              actionText: 'Sign In',
              onTap: () => context.go(
                redirect != null && redirect.isNotEmpty
                    ? '/login?redirect=${Uri.encodeComponent(redirect)}'
                    : '/login',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
