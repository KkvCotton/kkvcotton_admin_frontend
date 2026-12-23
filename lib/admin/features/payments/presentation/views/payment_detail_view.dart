import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/data/models/payment_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/payments/presentation/providers/payment_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class PaymentDetailView extends ConsumerStatefulWidget {
  final int paymentId;

  const PaymentDetailView({super.key, required this.paymentId});

  @override
  ConsumerState<PaymentDetailView> createState() => _PaymentDetailViewState();
}

class _PaymentDetailViewState extends ConsumerState<PaymentDetailView> {
  bool _isReverifying = false;
  static final DateFormat _headerDateFormat = DateFormat('dd MMM yyyy, HH:mm');

  Future<void> _handleReverify() async {
    setState(() => _isReverifying = true);
    try {
      final repo = ref.read(paymentRepositoryProvider);
      final updated = await repo.reverifyPayment(widget.paymentId);
      ref.invalidate(paymentDetailProvider(widget.paymentId));
      ref.invalidate(paymentsListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.successDark,
            content: Text('Re-verified with Razorpay: status is ${updated.status}'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Re-verification failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isReverifying = false);
    }
  }

  String _formatDateIst(DateTime date) {
    return '${_headerDateFormat.format(date.toLocal())} IST';
  }

  String _buildHeaderSubtitle(PaymentModel payment) {
    final parts = <String>[
      'Order #${payment.orderNumber ?? payment.orderId}',
    ];
    if (payment.customerName != null && payment.customerName!.trim().isNotEmpty) {
      parts.add(payment.customerName!.trim());
    }
    final statusWord = switch (payment.status.toUpperCase()) {
      'CAPTURED' => 'Captured',
      'REFUNDED' => 'Refunded',
      'PARTIALLY_REFUNDED' => 'Partially Refunded',
      'FAILED' => 'Failed',
      'AUTHORIZED' => 'Authorized',
      _ => 'Created',
    };
    parts.add('$statusWord ${_formatDateIst(payment.updatedAt ?? payment.createdAt)}');
    return parts.join(' · ');
  }

  Widget _buildHeaderStatusPill(PaymentModel payment) {
    final status = payment.status.toUpperCase();
    late final String label;
    late final Color bg;
    late final Color fg;

    if (status == 'CAPTURED') {
      label = payment.hmacVerified ? 'Captured · HMAC Verified' : 'Captured';
      bg = AppColors.successLight;
      fg = AppColors.successDark;
    } else if (status == 'PARTIALLY_REFUNDED') {
      label = 'Partially Refunded';
      bg = AppColors.warningLight;
      fg = AppColors.warningDark;
    } else if (status == 'REFUNDED') {
      label = 'Refunded';
      bg = AppColors.infoLight;
      fg = AppColors.info;
    } else if (status == 'FAILED') {
      label = 'Failed';
      bg = AppColors.errorLight;
      fg = AppColors.error;
    } else if (status == 'AUTHORIZED') {
      label = 'Authorized';
      bg = AppColors.warningLight;
      fg = AppColors.warningDark;
    } else {
      label = 'Created';
      bg = AppColors.warmCream;
      fg = AppColors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTypography.labelMedium.copyWith(
          color: fg,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  List<_AuditLogEntry> _buildAuditEntries(PaymentModel payment) {
    final entries = <_AuditLogEntry>[];

    for (final w in payment.webhookEvents) {
      entries.add(
        _AuditLogEntry(
          timestamp: w.createdAt,
          title: w.eventType,
          subtitle: w.errorMessage != null && w.errorMessage!.isNotEmpty
              ? w.errorMessage!
              : switch (w.eventType) {
                  'settlement.processed' => 'Credited to merchant nodal account',
                  'payment.captured' => 'Webhook signature verified & order confirmed',
                  'refund.processed' => 'Refund settlement recorded by Razorpay',
                  'payment.failed' => 'Gateway payment failure notification',
                  _ => 'Webhook processed (${w.processingStatus})',
                },
        ),
      );
    }

    for (final tx in payment.transactions) {
      final title = switch (tx.transactionType) {
        'PAYMENT_VERIFIED' => 'payment.verified',
        'PAYMENT_REVERIFIED' => 'payment.reverified',
        'REFUND_INITIATED' => 'refund.initiated',
        'SIGNATURE_VERIFICATION' => 'signature.verification',
        'ORDER_CREATION' => 'order.created',
        _ => tx.transactionType.toLowerCase(),
      };
      final subtitle = switch (tx.transactionType) {
        'PAYMENT_VERIFIED' => 'Signature verified by Spring Boot API',
        'PAYMENT_REVERIFIED' => 'Synchronized payment state from Razorpay (${tx.status})',
        'REFUND_INITIATED' => 'Refund dispatched to Razorpay (${tx.status})',
        'SIGNATURE_VERIFICATION' => 'HMAC signature check ${tx.status.toLowerCase()}',
        'ORDER_CREATION' => 'Razorpay order ${payment.razorpayOrderId} initialized',
        _ => 'Status: ${tx.status}',
      };
      entries.add(
        _AuditLogEntry(
          timestamp: tx.createdAt,
          title: title,
          subtitle: subtitle,
        ),
      );
    }

    if (entries.isEmpty) {
      entries.add(
        _AuditLogEntry(
          timestamp: payment.createdAt,
          title: payment.status == 'CAPTURED' ? 'payment.captured' : 'order.created',
          subtitle: payment.status == 'CAPTURED'
              ? 'Signature verified by Spring Boot API'
              : 'Razorpay order ${payment.razorpayOrderId} created',
        ),
      );
    }

    entries.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return entries;
  }

  @override
  Widget build(BuildContext context, ) {
    final authState = ref.watch(authNotifierProvider);
    final paymentAsync = ref.watch(paymentDetailProvider(widget.paymentId));
    final paymentData = paymentAsync.valueOrNull;

    return AdminLayout(
      title: paymentData != null
          ? (paymentData.razorpayPaymentId ?? paymentData.razorpayOrderId)
          : 'Payment #PAY-${widget.paymentId}',
      subtitle: paymentData != null
          ? _buildHeaderSubtitle(paymentData)
          : 'Retrieving Razorpay transaction details...',
      breadcrumbs: ['KKV Cotton', 'Finance', 'Payments', 'PAY-${widget.paymentId}'],
      backLabel: 'Back to Payments',
      onBack: () => context.go('/admin/payments'),
      topRightLabel: paymentData != null
          ? 'Gateway: ${paymentData.gatewayMode ?? 'Razorpay'}'
          : null,
      primaryAction: paymentData != null ? _buildHeaderStatusPill(paymentData) : null,
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: paymentAsync.when(
        loading: () => const LoadingIndicator(
          message: 'Retrieving transaction records from backend...',
        ),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(paymentDetailProvider(widget.paymentId)),
        ),
        data: (payment) {
          final isMobile = AppSpacing.isMobile(context);
          final leftColumn = Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildSettlementBreakdownCard(payment, isMobile),
              const SizedBox(height: AppSpacing.lg),
              _buildAuditLogCard(payment),
              if (payment.refunds.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.lg),
                _buildRefundHistoryCard(payment),
              ],
            ],
          );
          final rightColumn = _buildActionsCard(payment);

          if (isMobile) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                leftColumn,
                const SizedBox(height: AppSpacing.lg),
                rightColumn,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 65, child: leftColumn),
              const SizedBox(width: AppSpacing.lg),
              Expanded(flex: 35, child: rightColumn),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSettlementBreakdownCard(PaymentModel payment, bool isMobile) {
    final grossTile = _MetricTile(
      label: 'Gross Paid',
      value: CurrencyFormatter.format(payment.amount),
    );
    final feeTile = _MetricTile(
      label: 'Gateway Fee (2%)',
      value: CurrencyFormatter.format(payment.effectiveGatewayFee),
    );
    final netTile = _MetricTile(
      label: 'Net Settled',
      value: CurrencyFormatter.format(payment.effectiveNetSettled),
    );

    final methodLabel = (payment.paymentMethodDetail?.trim().isNotEmpty ?? false)
        ? payment.paymentMethodDetail!.trim()
        : 'Razorpay Checkout';
    final settlementLabel = (payment.settlementId?.trim().isNotEmpty ?? false)
        ? payment.settlementId!.trim()
        : (payment.isCapturedOrRefunded ? 'Pending Settlement' : 'Awaiting Capture');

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
          Text('Settlement Breakdown', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.lg),
          if (isMobile) ...[
            grossTile,
            const SizedBox(height: AppSpacing.sm),
            feeTile,
            const SizedBox(height: AppSpacing.sm),
            netTile,
          ] else
            Row(
              children: [
                Expanded(child: grossTile),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: feeTile),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: netTile),
              ],
            ),
          const Divider(height: AppSpacing.xl, color: AppColors.divider),
          if (isMobile) ...[
            _MetadataItem(label: 'Payment Method', value: methodLabel),
            const SizedBox(height: AppSpacing.md),
            _MetadataItem(label: 'Settlement ID', value: settlementLabel),
          ] else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _MetadataItem(
                    label: 'Payment Method',
                    value: methodLabel,
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: _MetadataItem(
                    label: 'Settlement ID',
                    value: settlementLabel,
                  ),
                ),
              ],
            ),
          if (payment.errorCode != null) ...[
            const SizedBox(height: AppSpacing.md),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: AppSpacing.roundedMd,
                border: Border.all(color: AppColors.errorBorder),
              ),
              child: Text(
                '${payment.errorCode}: ${payment.errorDescription ?? 'Gateway reported failure'}',
                style: AppTypography.bodySmall.copyWith(color: AppColors.error),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAuditLogCard(PaymentModel payment) {
    final entries = _buildAuditEntries(payment);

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
          Text('Webhook & Audit Log', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.lg),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 2,
                  margin: const EdgeInsets.only(top: 4, bottom: 4, right: AppSpacing.md),
                  color: AppColors.border,
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < entries.length; i++) ...[
                        Text(
                          entries[i].title,
                          style: AppTypography.headlineSmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${_formatDateIst(entries[i].timestamp)} · ${entries[i].subtitle}',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                        if (i < entries.length - 1) const SizedBox(height: AppSpacing.lg),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRefundHistoryCard(PaymentModel payment) {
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
          Text('Processed Refunds (${payment.refunds.length})', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.md),
          for (var i = 0; i < payment.refunds.length; i++) ...[
            if (i > 0) const Divider(height: AppSpacing.lg, color: AppColors.divider),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${CurrencyFormatter.format(payment.refunds[i].amount)} · ${payment.refunds[i].reason ?? 'Refund'}',
                        style: AppTypography.titleLarge,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${payment.refunds[i].razorpayRefundId ?? 'Pending ID'} · ${_formatDateIst(payment.refunds[i].createdAt)}',
                        style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                      ),
                      if (payment.refunds[i].internalNote != null &&
                          payment.refunds[i].internalNote!.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            payment.refunds[i].internalNote!,
                            style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                          ),
                        ),
                    ],
                  ),
                ),
                AppStatusBadge(status: payment.refunds[i].status),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionsCard(PaymentModel payment) {
    final canRefund =
        (payment.status.toUpperCase() == 'CAPTURED' ||
            payment.status.toUpperCase() == 'PARTIALLY_REFUNDED') &&
        payment.remainingRefundableAmount >= 1;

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
          Text('Actions', style: AppTypography.headlineSmall),
          const SizedBox(height: AppSpacing.lg),
          if (canRefund) ...[
            AppButton(
              text: 'Initiate Refund',
              icon: Icons.currency_rupee,
              variant: AppButtonVariant.primary,
              width: double.infinity,
              height: 44,
              onPressed: _isReverifying
                  ? null
                  : () => context.go('/admin/payments/${payment.id}/refund'),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          AppButton(
            text: 'Re-verify with Razorpay',
            icon: Icons.sync,
            variant: AppButtonVariant.outline,
            width: double.infinity,
            height: 44,
            isLoading: _isReverifying,
            onPressed: _handleReverify,
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceVariant,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: AppTypography.displaySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetadataItem extends StatelessWidget {
  final String label;
  final String value;

  const _MetadataItem({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 4),
        SelectableText(
          value,
          style: AppTypography.titleLarge.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _AuditLogEntry {
  final DateTime timestamp;
  final String title;
  final String subtitle;

  const _AuditLogEntry({
    required this.timestamp,
    required this.title,
    required this.subtitle,
  });
}
