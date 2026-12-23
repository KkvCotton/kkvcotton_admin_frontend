import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/data/models/payment_model.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class AuthorizeRefundDialog extends StatefulWidget {
  final PaymentModel payment;
  final double refundAmount;
  final bool isFullRefund;
  final String speed;
  final Future<void> Function() onConfirm;

  const AuthorizeRefundDialog({
    super.key,
    required this.payment,
    required this.refundAmount,
    required this.isFullRefund,
    required this.speed,
    required this.onConfirm,
  });

  static Future<bool?> show(
    BuildContext context, {
    required PaymentModel payment,
    required double refundAmount,
    required bool isFullRefund,
    required String speed,
    required Future<void> Function() onConfirm,
  }) {
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AuthorizeRefundDialog(
        payment: payment,
        refundAmount: refundAmount,
        isFullRefund: isFullRefund,
        speed: speed,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<AuthorizeRefundDialog> createState() => _AuthorizeRefundDialogState();
}

class _AuthorizeRefundDialogState extends State<AuthorizeRefundDialog> {
  bool _isSubmitting = false;

  String _extractDestination() {
    final detail = widget.payment.paymentMethodDetail?.trim() ?? '';
    if (detail.contains('·')) {
      final parts = detail.split('·');
      if (parts.length > 1 && parts.last.trim().isNotEmpty) {
        return parts.last.trim();
      }
    }
    return detail.isNotEmpty ? detail : 'the original payment method';
  }

  Future<void> _handleConfirm() async {
    setState(() => _isSubmitting = true);
    try {
      await widget.onConfirm();
      if (mounted) {
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Refund authorization failed: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final paymentRef = widget.payment.razorpayPaymentId ?? widget.payment.razorpayOrderId;
    final orderLabel = widget.payment.orderNumber ?? '${widget.payment.orderId}';
    final customerLabel = widget.payment.customerName != null && widget.payment.customerName!.isNotEmpty
        ? '${widget.payment.customerName} (#$orderLabel)'
        : 'Order #$orderLabel';
    final destination = _extractDestination();
    final timelineText = widget.speed == 'optimum'
        ? 'within minutes (subject to bank support)'
        : 'within 5–7 business days';

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.warningLight,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '₹',
                      style: AppTypography.headlineSmall.copyWith(
                        color: AppColors.warningDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Authorize Razorpay Refund?',
                          style: AppTypography.headlineSmall,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Irreversible financial action',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 18, color: AppColors.textSecondary),
                    onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
                    tooltip: 'Close',
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    padding: EdgeInsets.zero,
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.warmCream.withValues(alpha: 0.45),
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _summaryRow('Payment ID', paymentRef),
                    const SizedBox(height: AppSpacing.xs),
                    _summaryRow('Customer', customerLabel),
                    const Divider(height: AppSpacing.lg, color: AppColors.divider),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Refund Amount',
                          style: AppTypography.titleLarge.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Text(
                          '${CurrencyFormatter.format(widget.refundAmount)} (${widget.isFullRefund ? 'Full' : 'Partial'})',
                          style: AppTypography.headlineSmall.copyWith(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              RichText(
                text: TextSpan(
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                  children: [
                    const TextSpan(
                      text: 'The Spring Boot backend will dispatch this refund request to Razorpay and credit ',
                    ),
                    TextSpan(
                      text: destination,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    TextSpan(text: ' $timelineText.'),
                  ],
                ),
              ),
              const Divider(height: AppSpacing.xl, color: AppColors.divider),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton(
                    text: 'Cancel',
                    variant: AppButtonVariant.outline,
                    onPressed: _isSubmitting ? null : () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppButton(
                    text: 'Confirm Refund',
                    variant: AppButtonVariant.danger,
                    isLoading: _isSubmitting,
                    onPressed: _handleConfirm,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
