import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';

class MyOrdersView extends ConsumerWidget {
  const MyOrdersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(customerAuthProvider);
    final isMobile = ResponsiveLayout.isMobile(context);

    // Sample/live orders list for customer
    final orders = [
      {
        'id': 'KKV-ORD-2026-9021',
        'date': '18 Nov 2026',
        'status': 'IN_TRANSIT',
        'statusLabel': 'In Transit via BlueDart',
        'statusColor': AppColors.info,
        'itemCount': 2,
        'total': 2798.00,
        'summary': '1x Chettinad Handloom Saree, 1x Pure Cotton Dhoti',
      },
      {
        'id': 'KKV-ORD-2026-8840',
        'date': '10 Nov 2026',
        'status': 'DELIVERED',
        'statusLabel': 'Delivered',
        'statusColor': AppColors.success,
        'itemCount': 1,
        'total': 1899.00,
        'summary': '1x Traditional Pure Cotton Temple Saree',
      },
    ];

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 24,
          vertical: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'PURCHASE HISTORY',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.earthBrown,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'My Orders',
              style: (isMobile
                      ? AppTypography.headlineSmall
                      : AppTypography.headlineMedium)
                  .copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.deepCharcoal,
              ),
            ),
            const SizedBox(height: 24),

            if (!auth.isAuthenticated)
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppColors.warmCream.withValues(alpha: 0.5),
                  borderRadius: AppDimensions.borderRadiusLarge,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info_outline, color: AppColors.earthBrown),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(
                        'Sign in to synchronize and view past orders placed across your devices.',
                        style: AppTypography.bodyMedium,
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () => context.push('/login'),
                      style: ElevatedButton.styleFrom(backgroundColor: AppColors.earthBrown),
                      child: const Text('Sign In', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            ...orders.map((order) {
              return Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: AppDimensions.borderRadiusLarge,
                  border: Border.all(color: AppColors.borderSubtle),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          order['id'] as String,
                          style: AppTypography.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.deepCharcoal,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: (order['statusColor'] as Color).withValues(alpha: 0.12),
                            borderRadius: AppDimensions.borderRadiusSmall,
                            border: Border.all(color: (order['statusColor'] as Color).withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            order['statusLabel'] as String,
                            style: AppTypography.bodySmall.copyWith(
                              color: order['statusColor'] as Color,
                              fontWeight: FontWeight.w700,
                              fontSize: 11,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ordered on ${order['date']}',
                      style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                    ),
                    const SizedBox(height: 12),
                    const Divider(color: AppColors.borderSubtle),
                    const SizedBox(height: 12),
                    Text(
                      order['summary'] as String,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Total: ${CurrencyFormatter.format(order['total'] as double)}',
                          style: AppTypography.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.deepCharcoal,
                          ),
                        ),
                        OutlinedButton(
                          onPressed: () => context.push('/my-orders/${order['id']}'),
                          style: OutlinedButton.styleFrom(
                            side: const BorderSide(color: AppColors.earthBrown),
                            shape: RoundedRectangleBorder(
                              borderRadius: AppDimensions.borderRadiusMedium,
                            ),
                          ),
                          child: const Text('View Timeline & Details', style: TextStyle(color: AppColors.earthBrown)),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class OrderDetailView extends StatelessWidget {
  final String orderId;

  const OrderDetailView({super.key, required this.orderId});

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 24,
          vertical: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => context.pop(),
            ),
            const SizedBox(height: 12),
            Text(
              'ORDER DETAILS',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.earthBrown,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              orderId,
              style: AppTypography.headlineMedium.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.deepCharcoal,
              ),
            ),
            const SizedBox(height: 24),

            // Timeline Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Handloom Dispatch Timeline',
                    style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 20),
                  _buildTimelineStep(
                    icon: Icons.check_circle,
                    title: 'Order Confirmed & Weaving Queue Verified',
                    date: '18 Nov 2026, 10:30 AM',
                    isCompleted: true,
                  ),
                  _buildTimelineStep(
                    icon: Icons.inventory_2,
                    title: 'Quality Inspected & Packed at Coimbatore Handloom Center',
                    date: '18 Nov 2026, 03:45 PM',
                    isCompleted: true,
                  ),
                  _buildTimelineStep(
                    icon: Icons.local_shipping,
                    title: 'Dispatched via BlueDart Express (Tracking #BLU8921092)',
                    date: '19 Nov 2026, 08:15 AM',
                    isCompleted: true,
                    isActive: true,
                  ),
                  _buildTimelineStep(
                    icon: Icons.home,
                    title: 'Out for Delivery to Destination',
                    date: 'Expected by 21 Nov 2026',
                    isCompleted: false,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineStep({
    required IconData icon,
    required String title,
    required String date,
    required bool isCompleted,
    bool isActive = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: isCompleted
                  ? (isActive ? AppColors.earthBrown : AppColors.success)
                  : Colors.grey.shade200,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: Colors.white, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTypography.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepCharcoal,
                  ),
                ),
                Text(
                  date,
                  style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
