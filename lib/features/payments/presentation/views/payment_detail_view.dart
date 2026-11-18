import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/features/payments/presentation/providers/payment_provider.dart';
import 'initiate_refund_dialog.dart';

class PaymentDetailView extends ConsumerWidget {
  final int paymentId;

  const PaymentDetailView({super.key, required this.paymentId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final paymentAsync = ref.watch(paymentDetailProvider(paymentId));

    return AdminLayout(
      title: 'Payment Transaction Details',
      subtitle: 'Complete Razorpay transaction logs, verification payload audit, and refund reference records',
      breadcrumbs: ['KKV Cotton', 'Finance', 'Payments', 'PAY-$paymentId'],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: paymentAsync.when(
        loading: () => const LoadingIndicator(message: 'Retrieving transaction records from backend...'),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(paymentDetailProvider(paymentId)),
        ),
        data: (payment) {
          final canRefund = payment.status == 'CAPTURED' || payment.status == 'PARTIALLY_REFUNDED';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Bar
              Row(
                children: [
                  AppButton(
                    text: 'Back to Payments',
                    icon: Icons.arrow_back,
                    variant: AppButtonVariant.outline,
                    onPressed: () => context.go('/payments'),
                  ),
                  const Spacer(),
                  if (canRefund)
                    AppButton(
                      text: 'Initiate Refund',
                      icon: Icons.currency_exchange,
                      variant: AppButtonVariant.danger,
                      onPressed: () async {
                        final refunded = await InitiateRefundDialog.show(
                          context,
                          payment: payment,
                          onInitiateRefund: (amount, reason) async {
                            final repo = ref.read(paymentRepositoryProvider);
                            await repo.initiateRefund(
                              paymentId: payment.id,
                              orderId: payment.orderId,
                              amount: amount,
                              reason: reason,
                            );
                          },
                        );
                        if (refunded == true) {
                          ref.invalidate(paymentDetailProvider(paymentId));
                        }
                      },
                    ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Overview Banner
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: AppSpacing.roundedMd,
                        ),
                        child: const Icon(Icons.account_balance_wallet_outlined, color: AppColors.earthBrown, size: 28),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('PAY-${payment.id}', style: AppTypography.headlineMedium),
                                const SizedBox(width: AppSpacing.md),
                                AppStatusBadge(status: payment.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Linked Order: ${payment.orderNumber ?? "ORD-${payment.orderId}"} • Created: ${DateFormatter.formatDateTime(payment.createdAt)}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                      Text(
                        CurrencyFormatter.format(payment.amount),
                        style: AppTypography.displaySmall.copyWith(color: AppColors.earthBrown),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Razorpay Reference Attributes
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Razorpay Gateway Identifiers', style: AppTypography.headlineSmall),
                      const SizedBox(height: AppSpacing.md),
                      _buildInfoTile('Internal Transaction ID', 'PAY-${payment.id}'),
                      _buildInfoTile('Internal Order ID', '#${payment.orderId}'),
                      _buildInfoTile('Razorpay Order ID', payment.razorpayOrderId),
                      _buildInfoTile('Razorpay Payment ID', payment.razorpayPaymentId ?? 'Pending customer capture'),
                      _buildInfoTile('Settlement Currency', payment.currency),
                      _buildInfoTile('Payment Method Detail', payment.paymentMethodDetail ?? 'Netbanking / UPI / Card'),
                      if (payment.errorCode != null) ...[
                        const Divider(height: 16),
                        _buildInfoTile('Error Code', payment.errorCode!, isError: true),
                        _buildInfoTile('Error Description', payment.errorDescription ?? 'Payment failed at gateway', isError: true),
                      ],
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Refund Records
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Processed Refunds (${payment.refunds.length})', style: AppTypography.headlineSmall),
                      const SizedBox(height: AppSpacing.md),
                      if (payment.refunds.isEmpty)
                        const Text('No refunds have been initiated for this transaction.')
                      else
                        ListView.separated(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: payment.refunds.length,
                          separatorBuilder: (context, index) => const Divider(height: 16),
                          itemBuilder: (ctx, index) {
                            final refItem = payment.refunds[index];
                            return Row(
                              children: [
                                const Icon(Icons.history_toggle_off, color: AppColors.warning, size: 20),
                                const SizedBox(width: AppSpacing.md),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Refund: ${CurrencyFormatter.format(refItem.amount)} • Reason: ${refItem.reason ?? "N/A"}',
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                      ),
                                      Text(
                                        'Razorpay Refund ID: ${refItem.razorpayRefundId ?? "Pending"} • Date: ${DateFormatter.formatDateTime(refItem.createdAt)}',
                                        style: AppTypography.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                AppStatusBadge(status: refItem.status),
                              ],
                            );
                          },
                        ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Storefront Checkout Contract Architecture Card
              Card(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream.withValues(alpha: 0.5),
                    borderRadius: AppSpacing.roundedLg,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.security_outlined, color: AppColors.earthBrown, size: 20),
                          const SizedBox(width: AppSpacing.sm),
                          Text('Razorpay Storefront Security Contract', style: AppTypography.titleLarge),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      Text(
                        '1. The customer storefront requests order creation via backend API.\n'
                        '2. The backend responds with public key ID, order ID, and amount (Key Secret never sent to client).\n'
                        '3. Razorpay Standard Checkout opens in browser modal with backend order ID.\n'
                        '4. Upon customer authorization, browser receives payment_id and signature.\n'
                        '5. Storefront forwards payment_id and signature to backend verification endpoint.\n'
                        '6. Backend verifies HMAC SHA-256 signature using secret and confirms capture.\n'
                        '7. Order is marked as paid ONLY after backend verification confirmation.',
                        style: AppTypography.bodySmall.copyWith(height: 1.6),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoTile(String label, String value, {bool isError = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary)),
          SelectableText(
            value,
            style: AppTypography.bodyMedium.copyWith(
              fontWeight: FontWeight.w600,
              fontFamily: 'monospace',
              color: isError ? AppColors.error : AppColors.deepCharcoal,
            ),
          ),
        ],
      ),
    );
  }
}
