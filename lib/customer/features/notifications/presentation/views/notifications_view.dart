import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';

class NotificationsView extends StatelessWidget {
  const NotificationsView({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    final notifications = [
      {
        'title': 'Handloom Package Dispatched',
        'message': 'Your order #KKV-ORD-2026-9021 is on its way via BlueDart Express.',
        'time': '2 hours ago',
        'icon': Icons.local_shipping,
      },
      {
        'title': 'Festive Loom Drop Live',
        'message': 'Pure Chettinad organic cotton sarees now available with free delivery.',
        'time': 'Yesterday',
        'icon': Icons.celebration,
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
              'INBOX & UPDATES',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.earthBrown,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'Notifications',
              style: (isMobile
                      ? AppTypography.headlineSmall
                      : AppTypography.headlineMedium)
                  .copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.deepCharcoal,
              ),
            ),
            const SizedBox(height: 24),

            ...notifications.map(
              (n) => Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: AppDimensions.borderRadiusMedium,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.warmCream,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(n['icon'] as IconData, color: AppColors.earthBrown, size: 20),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                n['title'] as String,
                                style: AppTypography.titleSmall.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                n['time'] as String,
                                style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary, fontSize: 11),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            n['message'] as String,
                            style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
