import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import '../providers/customer_auth_provider.dart';
import 'customer_auth_shell.dart';

class CustomerOtpResetView extends ConsumerStatefulWidget {
  final String identifier;
  final String? maskedDestination;
  final String? devOtp;

  const CustomerOtpResetView({
    super.key,
    required this.identifier,
    this.maskedDestination,
    this.devOtp,
  });

  @override
  ConsumerState<CustomerOtpResetView> createState() =>
      _CustomerOtpResetViewState();
}

class _CustomerOtpResetViewState extends ConsumerState<CustomerOtpResetView> {
  static const int _otpLength = 6;
  static const int _initialCountdownSeconds = 45;

  final _formKey = GlobalKey<FormState>();
  late final List<TextEditingController> _otpControllers;
  late final List<FocusNode> _otpFocusNodes;
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureNew = true;
  bool _obscureConfirm = true;
  String? _otpError;
  String? _activeDevOtp;

  Timer? _resendTimer;
  int _secondsRemaining = _initialCountdownSeconds;
  bool _isResending = false;

  @override
  void initState() {
    super.initState();
    _otpControllers = List.generate(_otpLength, (_) => TextEditingController());
    _otpFocusNodes = List.generate(_otpLength, (_) => FocusNode());
    _activeDevOtp = widget.devOtp;
    _startCountdown();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(customerAuthProvider.notifier).clearError();
        if (widget.identifier.trim().isEmpty) {
          context.go('/forgot-password');
        }
      }
    });
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    for (final c in _otpControllers) {
      c.dispose();
    }
    for (final f in _otpFocusNodes) {
      f.dispose();
    }
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startCountdown() {
    _resendTimer?.cancel();
    setState(() => _secondsRemaining = _initialCountdownSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining <= 1) {
        timer.cancel();
        setState(() => _secondsRemaining = 0);
      } else {
        setState(() => _secondsRemaining -= 1);
      }
    });
  }

  String _formatCountdown(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String get _enteredOtp =>
      _otpControllers.map((c) => c.text.trim()).join();

  void _applyPastedDigits(String digits, int startIndex) {
    final clean = digits.replaceAll(RegExp(r'\D'), '');
    if (clean.isEmpty) return;

    var cursor = startIndex;
    for (var i = 0; i < clean.length && cursor < _otpLength; i++) {
      _otpControllers[cursor].text = clean[i];
      cursor++;
    }
    if (cursor < _otpLength) {
      _otpFocusNodes[cursor].requestFocus();
    } else {
      _otpFocusNodes[_otpLength - 1].requestFocus();
    }
    setState(() => _otpError = null);
  }

  Future<void> _handleResend() async {
    if (_secondsRemaining > 0 || _isResending) return;
    setState(() => _isResending = true);
    final result = await ref
        .read(customerAuthProvider.notifier)
        .requestPasswordResetOtp(widget.identifier);

    if (mounted) {
      setState(() {
        _isResending = false;
        if (result != null) {
          _activeDevOtp = result.devOtp;
        }
      });
      if (result != null) {
        _startCountdown();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.successDark,
            content: Text(
              'A new 6-digit verification code was sent to ${widget.maskedDestination ?? widget.identifier}.',
            ),
          ),
        );
      }
    }
  }

  Future<void> _submit() async {
    final otp = _enteredOtp;
    if (otp.length != _otpLength || !RegExp(r'^\d{6}$').hasMatch(otp)) {
      setState(() => _otpError = 'Please enter the complete 6-digit code.');
      return;
    }
    setState(() => _otpError = null);

    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await ref
        .read(customerAuthProvider.notifier)
        .resetPasswordWithOtp(
          identifier: widget.identifier,
          otp: otp,
          newPassword: _newPasswordController.text,
        );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.successDark,
          content: Text('Password updated successfully. Please sign in with your new password.'),
        ),
      );
      context.go('/login');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(customerAuthProvider);
    final destination = (widget.maskedDestination?.isNotEmpty ?? false)
        ? widget.maskedDestination!
        : widget.identifier;

    return CustomerAuthShell(
      heroAsset: 'assets/images/auth_loom_hero.jpg',
      heroEyebrow: 'VERIFY & SECURE',
      heroTitle: 'Confirm your one-time code and choose a new password.',
      heroSubtitle:
          'Your saved addresses, cotton orders, and provenance records remain protected throughout recovery.',
      backLabel: 'Back',
      onBack: () => context.go(
        '/forgot-password?identifier=${Uri.encodeComponent(widget.identifier)}',
      ),
      topRightLabel: 'Step 2 of 2',
      title: 'Verify code & set password',
      subtitleWidget: RichText(
        text: TextSpan(
          style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
          children: [
            const TextSpan(text: 'Enter the 6-digit code sent to '),
            TextSpan(
              text: '$destination.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
      errorMessage: _otpError ?? auth.errorMessage,
      formContent: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_activeDevOtp != null && _activeDevOtp!.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.sm,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Verification OTP: $_activeDevOtp',
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.earthBrownDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () => _applyPastedDigits(_activeDevOtp!, 0),
                      child: Text(
                        'Auto-fill',
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.earthBrown,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Verification Code',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                _secondsRemaining > 0
                    ? Text(
                        'Resend code in ${_formatCountdown(_secondsRemaining)}',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      )
                    : InkWell(
                        onTap: _isResending ? null : _handleResend,
                        borderRadius: AppSpacing.roundedSm,
                        child: Text(
                          _isResending ? 'Sending...' : 'Resend code',
                          style: AppTypography.labelMedium.copyWith(
                            color: AppColors.earthBrownDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Row(
              children: [
                for (var i = 0; i < _otpLength; i++) ...[
                  Expanded(
                    child: _OtpDigitField(
                      controller: _otpControllers[i],
                      focusNode: _otpFocusNodes[i],
                      onChanged: (val) {
                        if (val.length > 1) {
                          _applyPastedDigits(val, i);
                          return;
                        }
                        if (val.isNotEmpty && i < _otpLength - 1) {
                          _otpFocusNodes[i + 1].requestFocus();
                        } else if (val.isEmpty && i > 0) {
                          _otpFocusNodes[i - 1].requestFocus();
                        }
                        if (_otpError != null) {
                          setState(() => _otpError = null);
                        }
                      },
                      onBackspaceEmpty: () {
                        if (i > 0) {
                          _otpControllers[i - 1].clear();
                          _otpFocusNodes[i - 1].requestFocus();
                        }
                      },
                    ),
                  ),
                  if (i < _otpLength - 1) const SizedBox(width: AppSpacing.sm),
                ],
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'New Password',
              hint: 'Enter new password',
              controller: _newPasswordController,
              obscureText: _obscureNew,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureNew
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
                onPressed: () => setState(() => _obscureNew = !_obscureNew),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) return 'New password is required';
                if (v.length < 8) {
                  return 'Use at least 8 characters with letters and numbers';
                }
                return null;
              },
            ),
            const SizedBox(height: 6),
            Text(
              'Use at least 8 characters with a mix of letters and numbers.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            AppTextField(
              label: 'Confirm New Password',
              hint: 'Re-enter new password',
              controller: _confirmPasswordController,
              obscureText: _obscureConfirm,
              suffixIcon: IconButton(
                icon: Icon(
                  _obscureConfirm
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                  size: 18,
                  color: AppColors.textTertiary,
                ),
                onPressed: () =>
                    setState(() => _obscureConfirm = !_obscureConfirm),
              ),
              validator: (v) {
                if (v == null || v.isEmpty) {
                  return 'Please confirm your new password';
                }
                if (v != _newPasswordController.text) {
                  return 'Passwords do not match';
                }
                return null;
              },
              onFieldSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: AppSpacing.lg),
            AppButton(
              text: 'Update Password',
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

class _OtpDigitField extends StatefulWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final ValueChanged<String> onChanged;
  final VoidCallback onBackspaceEmpty;

  const _OtpDigitField({
    required this.controller,
    required this.focusNode,
    required this.onChanged,
    required this.onBackspaceEmpty,
  });

  @override
  State<_OtpDigitField> createState() => _OtpDigitFieldState();
}

class _OtpDigitFieldState extends State<_OtpDigitField> {
  final FocusNode _listenerFocusNode = FocusNode(skipTraversal: true);

  @override
  void dispose() {
    _listenerFocusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KeyboardListener(
      focusNode: _listenerFocusNode,
      onKeyEvent: (event) {
        if (event is KeyDownEvent &&
            event.logicalKey == LogicalKeyboardKey.backspace &&
            widget.controller.text.isEmpty) {
          widget.onBackspaceEmpty();
        }
      },
      child: TextFormField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        textAlign: TextAlign.center,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        style: AppTypography.headlineSmall.copyWith(
          color: AppColors.deepCharcoal,
          fontWeight: FontWeight.w600,
        ),
        onChanged: widget.onChanged,
        decoration: InputDecoration(
          counterText: '',
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
          enabledBorder: OutlineInputBorder(
            borderRadius: AppSpacing.roundedMd,
            borderSide: const BorderSide(color: AppColors.border, width: 1),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: AppSpacing.roundedMd,
            borderSide: const BorderSide(color: AppColors.earthBrown, width: 1.5),
          ),
        ),
      ),
    );
  }
}
