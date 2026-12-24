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

class CustomerForgotPasswordView extends ConsumerStatefulWidget {
  final String? initialIdentifier;

  const CustomerForgotPasswordView({super.key, this.initialIdentifier});

  @override
  ConsumerState<CustomerForgotPasswordView> createState() =>
      _CustomerForgotPasswordViewState();
}

class _CustomerForgotPasswordViewState
    extends ConsumerState<CustomerForgotPasswordView> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _identifierController;

  @override
  void initState() {
    super.initState();
    _identifierController = TextEditingController(
      text: widget.initialIdentifier ?? '',
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(customerAuthProvider.notifier).clearError();
    });
  }

  @override
  void dispose() {
    _identifierController.dispose();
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

    final identifier = _identifierController.text.trim();
    final result = await ref
        .read(customerAuthProvider.notifier)
        .requestPasswordResetOtp(identifier);

    if (result != null && mounted) {
      final params = <String, String>{
        'identifier': result.identifier.isNotEmpty
            ? result.identifier
            : identifier,
        'masked': result.maskedDestination.isNotEmpty
            ? result.maskedDestination
            : identifier,
        if (result.devOtp != null && result.devOtp!.isNotEmpty)
          'devOtp': result.devOtp!,
      };
      final uri = Uri(path: '/verify-otp', queryParameters: params);
      context.go(uri.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(customerAuthProvider);

    return CustomerAuthShell(
      heroAsset: 'assets/images/auth_farm_hero.jpg',
      heroEyebrow: 'ACCOUNT RECOVERY',
      heroTitle: 'Get back to your saved cotton pieces in seconds.',
      heroSubtitle: "We'll send a one-time verification code to verify your identity and keep your order history secure.",
      backLabel: 'Back to Sign In',
      onBack: () => context.go('/login'),
      topRightLabel: 'Account Recovery',
      title: 'Reset your password',
      subtitleWidget: Text(
        'Enter the email address or mobile number linked to your KKV Cotton account.',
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
              label: 'Email or Mobile Number',
              hint: 'ananya.krishnan@kkvmail.in',
              controller: _identifierController,
              keyboardType: TextInputType.emailAddress,
              validator: _validateIdentifier,
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              text: 'Send Reset Link',
              variant: AppButtonVariant.primary,
              width: double.infinity,
              height: 46,
              isLoading: auth.isLoading,
              onPressed: _submit,
            ),
            CustomerAuthFooterPrompt(
              prompt: 'Remembered your password?',
              actionText: 'Sign In',
              onTap: () => context.go('/login'),
            ),
          ],
        ),
      ),
    );
  }
}
