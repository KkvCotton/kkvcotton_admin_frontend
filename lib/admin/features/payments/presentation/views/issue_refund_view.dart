import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/data/models/payment_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/presentation/providers/payment_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/presentation/views/authorize_refund_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class IssueRefundView extends ConsumerStatefulWidget {
  final int paymentId;

  const IssueRefundView({super.key, required this.paymentId});

  @override
  ConsumerState<IssueRefundView> createState() => _IssueRefundViewState();
}

class _IssueRefundViewState extends ConsumerState<IssueRefundView> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  bool _isFullRefund = true;
  bool _initialized = false;
  String _selectedSpeed = 'normal';
  String _selectedReason = 'Customer Return Approved';

  static const List<String> _refundReasons = [
    'Customer Return Approved',
    'Damaged or Defective Item',
    'Order Cancelled by Customer',
    'Duplicate Payment Captured',
    'Out of Stock / Fulfillment Cancellation',
    'Other',
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  String _formatEditableAmount(double value) {
    if (value == value.roundToDouble()) {
      return value.toStringAsFixed(0);
    }
    return value.toStringAsFixed(2);
  }

  String _formatDestination(PaymentModel payment) {
    final raw = payment.paymentMethodDetail?.trim() ?? '';
    if (raw.isEmpty) return 'Original Payment Method';
    if (raw.contains('·')) {
      final parts = raw.split('·');
      if (parts.length == 2) {
        return '${parts[0].trim()} (${parts[1].trim()})';
      }
    }
    return raw;
  }

  void _ensureInitialized(PaymentModel payment) {
    if (_initialized) return;
    _initialized = true;
    final refundable = payment.remainingRefundableAmount;
    _amountController.text = _formatEditableAmount(refundable);
  }

  Future<void> _onAuthorizePressed(PaymentModel payment) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final maxRefundable = payment.remainingRefundableAmount;
    final refundAmount = double.tryParse(_amountController.text.trim()) ?? 0.0;
    if (refundAmount < 1 || refundAmount > maxRefundable) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text(
            'Refund amount must be between ₹1 and ${CurrencyFormatter.format(maxRefundable)}.',
          ),
        ),
      );
      return;
    }

    final confirmed = await AuthorizeRefundDialog.show(
      context,
      payment: payment,
      refundAmount: refundAmount,
      isFullRefund: _isFullRefund && (refundAmount - maxRefundable).abs() < 0.01,
      speed: _selectedSpeed,
      onConfirm: () async {
        final repo = ref.read(paymentRepositoryProvider);
        await repo.initiateRefund(
          paymentId: payment.id,
          orderId: payment.orderId,
          amount: refundAmount,
          reason: _selectedReason,
          speed: _selectedSpeed,
          internalNote: _noteController.text.trim(),
        );
      },
    );

    if (confirmed == true && mounted) {
      ref.invalidate(paymentDetailProvider(widget.paymentId));
      ref.invalidate(paymentsListProvider);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.successDark,
          content: Text(
            'Refund of ${CurrencyFormatter.format(refundAmount)} authorized with Razorpay.',
          ),
        ),
      );
      context.go('/admin/payments/${widget.paymentId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final paymentAsync = ref.watch(paymentDetailProvider(widget.paymentId));

    final paymentData = paymentAsync.valueOrNull;
    final orderLabel = paymentData?.orderNumber ?? (paymentData != null ? '${paymentData.orderId}' : '${widget.paymentId}');
    final customerSuffix = paymentData?.customerName != null && paymentData!.customerName!.isNotEmpty
        ? ' (${paymentData.customerName})'
        : '';

    return AdminLayout(
      title: 'Issue Customer Refund',
      subtitle: paymentData != null
          ? 'Authorize a full or partial Razorpay refund for Order #$orderLabel$customerSuffix.'
          : 'Loading payment transaction details...',
      breadcrumbs: ['KKV Cotton', 'Finance', 'Payments', 'PAY-${widget.paymentId}', 'Refund'],
      backLabel: 'Back to Payment Details',
      onBack: () => context.go('/admin/payments/${widget.paymentId}'),
      topRightLabel: paymentData != null
          ? (paymentData.razorpayPaymentId ?? paymentData.razorpayOrderId)
          : null,
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: paymentAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading payment configuration...'),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(paymentDetailProvider(widget.paymentId)),
        ),
        data: (payment) {
          _ensureInitialized(payment);
          final maxRefundable = payment.remainingRefundableAmount;
          final isRefundEligible =
              (payment.status == 'CAPTURED' || payment.status == 'PARTIALLY_REFUNDED') &&
                  maxRefundable >= 1;

          if (!isRefundEligible) {
            return Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppSpacing.roundedLg,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Refund Unavailable', style: AppTypography.headlineSmall),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'This payment (${payment.status}) has ${CurrencyFormatter.format(maxRefundable)} remaining refundable balance.',
                    style: AppTypography.bodyMedium,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppButton(
                    text: 'Return to Payment Details',
                    variant: AppButtonVariant.outline,
                    onPressed: () => context.go('/admin/payments/${payment.id}'),
                  ),
                ],
              ),
            );
          }

          final isMobile = AppSpacing.isMobile(context);

          final leftCard = _buildConfigurationCard(payment, maxRefundable, isMobile);
          final rightColumn = _buildRightColumn(payment);

          return Form(
            key: _formKey,
            child: isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      leftCard,
                      const SizedBox(height: AppSpacing.lg),
                      rightColumn,
                    ],
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 65, child: leftCard),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(flex: 35, child: rightColumn),
                    ],
                  ),
          );
        },
      ),
    );
  }

  Widget _buildConfigurationCard(PaymentModel payment, double maxRefundable, bool isMobile) {
    final fullOption = _RefundOptionCard(
      title: 'Full Refund',
      subtitle: payment.alreadyRefundedAmount > 0
          ? '${CurrencyFormatter.format(maxRefundable)} (100% of remaining refundable)'
          : '${CurrencyFormatter.format(maxRefundable)} (100% of captured amount)',
      selected: _isFullRefund,
      onTap: () {
        setState(() {
          _isFullRefund = true;
          _amountController.text = _formatEditableAmount(maxRefundable);
        });
      },
    );

    final partialOption = _RefundOptionCard(
      title: 'Partial Refund',
      subtitle: 'Specify custom line-item amount',
      selected: !_isFullRefund,
      onTap: () {
        setState(() {
          _isFullRefund = false;
        });
      },
    );

    final amountField = AppTextField(
      label: 'Refund Amount (INR)',
      controller: _amountController,
      readOnly: _isFullRefund,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: [
        FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d{0,2}')),
      ],
      validator: (val) {
        final parsed = double.tryParse((val ?? '').trim());
        if (parsed == null || parsed < 1) {
          return 'Minimum refund amount is ₹1.00';
        }
        if (parsed > maxRefundable) {
          return 'Cannot exceed ${CurrencyFormatter.format(maxRefundable)}';
        }
        return null;
      },
    );

    final speedDropdown = AppFormDropdown<String>(
      label: 'Refund Speed',
      value: _selectedSpeed,
      items: const [
        DropdownMenuItem(
          value: 'normal',
          child: Text('Normal (5–7 Business Days · ₹0 Fee)'),
        ),
        DropdownMenuItem(
          value: 'optimum',
          child: Text('Instant / Optimum (Priority)'),
        ),
      ],
      onChanged: (val) {
        if (val != null) setState(() => _selectedSpeed = val);
      },
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Refund Configuration', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.lg),
          if (isMobile) ...[
            fullOption,
            const SizedBox(height: AppSpacing.sm),
            partialOption,
          ] else
            Row(
              children: [
                Expanded(child: fullOption),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: partialOption),
              ],
            ),
          const SizedBox(height: AppSpacing.lg),
          if (isMobile) ...[
            amountField,
            const SizedBox(height: AppSpacing.md),
            speedDropdown,
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: amountField),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: speedDropdown),
              ],
            ),
          const SizedBox(height: AppSpacing.md),
          AppFormDropdown<String>(
            label: 'Refund Reason',
            value: _selectedReason,
            items: [
              for (final reason in _refundReasons)
                DropdownMenuItem(value: reason, child: Text(reason)),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _selectedReason = val);
            },
          ),
          const SizedBox(height: AppSpacing.md),
          AppTextField(
            label: 'Internal Finance Note',
            hint: 'Add hub inspection notes, return reference, or finance approval details...',
            controller: _noteController,
            maxLines: 3,
          ),
        ],
      ),
    );
  }

  Widget _buildRightColumn(PaymentModel payment) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.xl),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: AppSpacing.roundedLg,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Transaction Summary', style: AppTypography.headlineSmall),
              const SizedBox(height: AppSpacing.lg),
              _summaryRow(
                'Original Paid',
                CurrencyFormatter.format(payment.amount),
              ),
              if (payment.alreadyRefundedAmount > 0) ...[
                const SizedBox(height: AppSpacing.sm),
                _summaryRow(
                  'Already Refunded',
                  CurrencyFormatter.format(payment.alreadyRefundedAmount),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              _summaryRow(
                'Refund Destination',
                _formatDestination(payment),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        AppButton(
          text: 'Authorize Refund',
          variant: AppButtonVariant.primary,
          width: double.infinity,
          height: 46,
          onPressed: () => _onAuthorizePressed(payment),
        ),
        const SizedBox(height: AppSpacing.sm),
        AppButton(
          text: 'Cancel',
          variant: AppButtonVariant.outline,
          width: double.infinity,
          height: 46,
          onPressed: () => context.go('/admin/payments/${widget.paymentId}'),
        ),
      ],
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
        const SizedBox(width: AppSpacing.sm),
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

class _RefundOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _RefundOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedMd,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.md),
        decoration: BoxDecoration(
          color: selected ? AppColors.warmCream.withValues(alpha: 0.45) : AppColors.surface,
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(
            color: selected ? AppColors.earthBrown : AppColors.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 18,
              height: 18,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.surface : AppColors.surface,
                border: Border.all(
                  color: selected ? AppColors.earthBrown : AppColors.textTertiary,
                  width: selected ? 5.5 : 1.5,
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.titleLarge.copyWith(
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
