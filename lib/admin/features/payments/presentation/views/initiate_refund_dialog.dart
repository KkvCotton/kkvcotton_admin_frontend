import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/data/models/payment_model.dart';

class InitiateRefundDialog extends StatefulWidget {
  final PaymentModel payment;
  final Future<void> Function(double amount, String reason) onInitiateRefund;

  const InitiateRefundDialog({
    super.key,
    required this.payment,
    required this.onInitiateRefund,
  });

  static Future<bool?> show(
    BuildContext context, {
    required PaymentModel payment,
    required Future<void> Function(double amount, String reason) onInitiateRefund,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => InitiateRefundDialog(payment: payment, onInitiateRefund: onInitiateRefund),
    );
  }

  @override
  State<InitiateRefundDialog> createState() => _InitiateRefundDialogState();
}

class _InitiateRefundDialogState extends State<InitiateRefundDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _amountController;
  final _reasonController = TextEditingController();

  bool _isFullRefund = true;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _amountController = TextEditingController(text: widget.payment.amount.toStringAsFixed(2));
  }

  @override
  void dispose() {
    _amountController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final refundAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    if (refundAmount <= 0 || refundAmount > widget.payment.amount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Refund amount must be between ₹1 and ${CurrencyFormatter.format(widget.payment.amount)}'),
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await widget.onInitiateRefund(refundAmount, _reasonController.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.error, content: Text('Refund initiation failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedLg),
      child: Container(
        width: 480,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: AppColors.errorLight,
                      borderRadius: AppSpacing.roundedSm,
                    ),
                    child: const Icon(Icons.currency_exchange, color: AppColors.error, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text('Initiate Razorpay Refund', style: AppTypography.headlineSmall),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Payment Ref: ${widget.payment.razorpayPaymentId ?? "PAY-${widget.payment.id}"} • Total Paid: ${CurrencyFormatter.format(widget.payment.amount)}',
                style: AppTypography.bodySmall,
              ),
              const SizedBox(height: AppSpacing.md),

              // Type Selector
              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Full Refund')),
                      selected: _isFullRefund,
                      selectedColor: AppColors.warmCream,
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: _isFullRefund ? AppColors.earthBrown : AppColors.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (val) {
                        setState(() {
                          _isFullRefund = true;
                          _amountController.text = widget.payment.amount.toStringAsFixed(2);
                        });
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('Partial Refund')),
                      selected: !_isFullRefund,
                      selectedColor: AppColors.warmCream,
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: !_isFullRefund ? AppColors.earthBrown : AppColors.textSecondary,
                        fontWeight: FontWeight.bold,
                      ),
                      onSelected: (val) {
                        setState(() {
                          _isFullRefund = false;
                        });
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              AppTextField(
                label: 'Refund Amount (₹) *',
                hint: '0.00',
                controller: _amountController,
                enabled: !_isFullRefund,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                validator: (v) => FormValidators.positiveNumber(v, 'Refund amount'),
              ),
              const SizedBox(height: AppSpacing.md),

              AppTextField(
                label: 'Mandatory Refund Audit Reason *',
                hint: 'e.g. Return received and verified, quality dissatisfaction, defective weave...',
                controller: _reasonController,
                maxLines: 2,
                validator: (v) => FormValidators.required(v, 'Refund reason is mandatory'),
              ),
              const SizedBox(height: AppSpacing.lg),

              Container(
                padding: const EdgeInsets.all(AppSpacing.sm),
                decoration: BoxDecoration(
                  color: AppColors.warningLight,
                  borderRadius: AppSpacing.roundedSm,
                  border: Border.all(color: AppColors.warningBorder),
                ),
                child: Text(
                  'The refund request will be securely communicated to the backend Razorpay integration. Duplicate submission prevention is strictly enforced.',
                  style: AppTypography.bodySmall.copyWith(color: AppColors.warning, fontSize: 11),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton(
                    text: 'Cancel',
                    variant: AppButtonVariant.outline,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppButton(
                    text: 'Authorize & Process Refund',
                    variant: AppButtonVariant.danger,
                    isLoading: _isLoading,
                    onPressed: _handleSubmit,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
