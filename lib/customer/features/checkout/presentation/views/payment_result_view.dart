import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/addresses/presentation/providers/saved_addresses_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/orders/presentation/views/my_orders_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/orders/presentation/views/order_lookup_helpers.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/providers/products_provider.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class PaymentResultView extends ConsumerWidget {
  final String orderId;
  final String status;
  final String paymentMethod;
  final double? amount;

  const PaymentResultView({
    super.key,
    required this.orderId,
    required this.status,
    required this.paymentMethod,
    this.amount,
  });

  static final DateFormat _etaDateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _paidOnFormat = DateFormat('dd MMM yyyy · hh:mm a');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSuccess = status.toLowerCase() == 'success';
    final isMobile = ResponsiveLayout.isMobile(context);
    final auth = ref.watch(customerAuthProvider);
    final ordersAsync = ref.watch(customerMyOrdersProvider);
    final productsAsync =
        ref.watch(customerProductsProvider(const ProductFilterParams(size: 100)));
    final addresses = ref.watch(savedAddressesProvider);

    final orders = ordersAsync.valueOrNull ?? const [];
    final matchedOrder = findOrderByParam(orders, orderId);
    final productById = buildCatalogProductMap(productsAsync.valueOrNull);

    final customerName = (matchedOrder?.customerName != null &&
            matchedOrder!.customerName!.trim().isNotEmpty)
        ? matchedOrder.customerName!.trim()
        : (auth.customerName?.trim().isNotEmpty == true
            ? auth.customerName!.trim()
            : 'Customer');
    final firstName = customerName.split(RegExp(r'\s+')).first;

    final orderDate = matchedOrder?.orderDate ?? DateTime.now();
    final etaDate = orderDate.add(const Duration(days: 3));
    final displayOrderNumber = matchedOrder?.orderNumber ?? orderId;
    final paidAmount = matchedOrder?.totalAmount ?? amount ?? 0.0;

    final isRazorpay = paymentMethod.toUpperCase() == 'RAZORPAY';
    final paymentCaption =
        isRazorpay ? 'Payment Captured via Razorpay' : 'Confirmed via Cash on Delivery';
    final paymentModeValue =
        isRazorpay ? 'Razorpay Online' : 'Cash on Delivery';

    final txId = matchedOrder != null
        ? 'KKV-TXN-${matchedOrder.id}-${matchedOrder.orderNumber}'
        : 'KKV-TXN-$orderId';

    SavedAddressItem? defaultAddr;
    if (addresses.isNotEmpty) {
      defaultAddr = addresses.firstWhere(
        (a) => a.isDefault,
        orElse: () => addresses.first,
      );
    }

    final deliverTitle = defaultAddr != null
        ? '${defaultAddr.recipientName} (${defaultAddr.label})'
        : customerName;
    final deliverAddress = (matchedOrder?.shippingAddressSnapshot != null &&
            matchedOrder!.shippingAddressSnapshot!.trim().isNotEmpty)
        ? matchedOrder.shippingAddressSnapshot!.trim()
        : (defaultAddr?.formattedAddress ??
            'Delivery address recorded with your order.');

    final lotCodes = <String>[];
    if (matchedOrder != null) {
      for (final item in matchedOrder.items) {
        final lot = productById[item.productId]?.lotCode;
        if (lot != null && lot.trim().isNotEmpty && !lotCodes.contains(lot.trim())) {
          lotCodes.add(lot.trim());
        }
      }
    }

    final passportLinkLabel = lotCodes.isNotEmpty
        ? 'View ${lotCodes.map((c) => 'Lot #$c').join(' & ')} Passport${lotCodes.length > 1 ? 's' : ''}'
        : 'Inspect Cotton Passports';
    final passportRoute = lotCodes.isNotEmpty
        ? '/traceability?q=${Uri.encodeComponent(lotCodes.first)}'
        : '/traceability';

    final trackRoute = matchedOrder != null
        ? '/my-orders/${matchedOrder.id}/track'
        : '/my-orders';

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: AppSpacing.xl,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 820),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Top Confirmation Card
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: isMobile ? AppSpacing.lg : AppSpacing.xxl,
                    vertical: AppSpacing.xxl,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppSpacing.roundedXl,
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: isSuccess
                              ? AppColors.successLight
                              : AppColors.errorLight,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          isSuccess
                              ? Icons.check_circle_outline
                              : Icons.error_outline,
                          size: 24,
                          color:
                              isSuccess ? AppColors.success : AppColors.error,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        isSuccess ? paymentCaption : 'Payment Unsuccessful',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        isSuccess
                            ? 'Thank you, $firstName. Your order is confirmed.'
                            : 'Payment could not be completed.',
                        textAlign: TextAlign.center,
                        style: (isMobile
                                ? AppTypography.headlineLarge
                                : AppTypography.displayMedium)
                            .copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.sm),
                      if (isSuccess)
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                            style: AppTypography.bodyMedium.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.55,
                            ),
                            children: [
                              const TextSpan(text: 'Order '),
                              TextSpan(
                                text: '#$displayOrderNumber',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.deepCharcoal,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const TextSpan(
                                text:
                                    ' has been sent to our Coimbatore mill for plastic-free packing.\nEstimated delivery by ',
                              ),
                              TextSpan(
                                text: _etaDateFormat.format(etaDate),
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.deepCharcoal,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const TextSpan(text: '.'),
                            ],
                          ),
                        )
                      else
                        Text(
                          'No funds were captured. You can retry checkout or return to your shopping cart.',
                          textAlign: TextAlign.center,
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      const SizedBox(height: AppSpacing.xl),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          SizedBox(
                            height: 42,
                            child: ElevatedButton.icon(
                              onPressed: () => context.go(
                                isSuccess ? trackRoute : '/cart',
                              ),
                              icon: Icon(
                                isSuccess
                                    ? Icons.local_shipping_outlined
                                    : Icons.shopping_bag_outlined,
                                size: 16,
                                color: AppColors.cottonWhite,
                              ),
                              label: Text(
                                isSuccess ? 'Track Shipment' : 'Return to Cart',
                                style: AppTypography.labelLarge.copyWith(
                                  color: AppColors.cottonWhite,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.earthBrownDark,
                                foregroundColor: AppColors.cottonWhite,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.lg,
                                ),
                                shape: const RoundedRectangleBorder(
                                  borderRadius: AppSpacing.roundedMd,
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: 42,
                            child: OutlinedButton(
                              onPressed: () => context.go('/products'),
                              style: OutlinedButton.styleFrom(
                                backgroundColor: AppColors.surface,
                                foregroundColor: AppColors.deepCharcoal,
                                side: const BorderSide(color: AppColors.border),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacing.lg,
                                ),
                                shape: const RoundedRectangleBorder(
                                  borderRadius: AppSpacing.roundedMd,
                                ),
                              ),
                              child: Text(
                                'Continue Shopping',
                                style: AppTypography.labelLarge.copyWith(
                                  color: AppColors.deepCharcoal,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (isSuccess) ...[
                  const SizedBox(height: AppSpacing.lg),
                  // 2. Bottom 2-Column Receipt & Delivery Card
                  if (isMobile) ...[
                    _buildReceiptCard(
                      txId: txId,
                      paymentMode: paymentModeValue,
                      paidOn: _paidOnFormat.format(orderDate),
                      paidAmount: paidAmount,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _buildDeliveryCard(
                      context: context,
                      deliverTitle: deliverTitle,
                      deliverAddress: deliverAddress,
                      passportLinkLabel: passportLinkLabel,
                      passportRoute: passportRoute,
                    ),
                  ] else
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _buildReceiptCard(
                              txId: txId,
                              paymentMode: paymentModeValue,
                              paidOn: _paidOnFormat.format(orderDate),
                              paidAmount: paidAmount,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            child: _buildDeliveryCard(
                              context: context,
                              deliverTitle: deliverTitle,
                              deliverAddress: deliverAddress,
                              passportLinkLabel: passportLinkLabel,
                              passportRoute: passportRoute,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: AppSpacing.xl),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReceiptCard({
    required String txId,
    required String paymentMode,
    required String paidOn,
    required double paidAmount,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedXl,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Payment Receipt',
            style: AppTypography.titleLarge.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _ReceiptRow('Transaction ID', txId),
          _ReceiptRow('Payment Method', paymentMode),
          _ReceiptRow('Paid On', paidOn),
          const Divider(height: AppSpacing.lg, color: AppColors.divider),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Amount Paid',
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                CurrencyFormatter.format(paidAmount),
                style: AppTypography.headlineSmall.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryCard({
    required BuildContext context,
    required String deliverTitle,
    required String deliverAddress,
    required String passportLinkLabel,
    required String passportRoute,
  }) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.warmCream.withValues(alpha: 0.65),
        borderRadius: AppSpacing.roundedXl,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DELIVERING TO',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textTertiary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.9,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                deliverTitle,
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                deliverAddress,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.45,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          InkWell(
            onTap: () => context.push(passportRoute),
            borderRadius: AppSpacing.roundedSm,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: Text(
                      passportLinkLabel,
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.arrow_forward,
                    size: 14,
                    color: AppColors.deepCharcoal,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;

  const _ReceiptRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
