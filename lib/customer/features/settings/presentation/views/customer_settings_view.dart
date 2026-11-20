import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';

class CustomerSettingsView extends StatefulWidget {
  const CustomerSettingsView({super.key});

  @override
  State<CustomerSettingsView> createState() => _CustomerSettingsViewState();
}

class _CustomerSettingsViewState extends State<CustomerSettingsView> {
  bool _orderUpdates = true;
  bool _weavingDrops = true;
  bool _smsNotifications = true;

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
            Text(
              'APPLICATION PREFERENCES',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.earthBrown,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'Customer Settings',
              style: (isMobile
                      ? AppTypography.headlineSmall
                      : AppTypography.headlineMedium)
                  .copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.deepCharcoal,
              ),
            ),
            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Notification Preferences', style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    title: const Text('Order Status & Dispatch Tracking'),
                    subtitle: const Text('Real-time notifications when your handloom items ship'),
                    value: _orderUpdates,
                    activeThumbColor: AppColors.earthBrown,
                    onChanged: (v) => setState(() => _orderUpdates = v),
                  ),
                  const Divider(color: AppColors.borderSubtle),
                  SwitchListTile(
                    title: const Text('New Loom Arrivals & Festive Drops'),
                    subtitle: const Text('Alerts on limited edition pure cotton saree releases'),
                    value: _weavingDrops,
                    activeThumbColor: AppColors.earthBrown,
                    onChanged: (v) => setState(() => _weavingDrops = v),
                  ),
                  const Divider(color: AppColors.borderSubtle),
                  SwitchListTile(
                    title: const Text('SMS Delivery Updates'),
                    subtitle: const Text('Receive Courier tracking link on your registered phone'),
                    value: _smsNotifications,
                    activeThumbColor: AppColors.earthBrown,
                    onChanged: (v) => setState(() => _smsNotifications = v),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('About KKV Cotton', style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 12),
                  const Text('App Version: 1.0.0 (Pure Handloom Release)'),
                  const SizedBox(height: 4),
                  const Text('Platform: Flutter Multi-platform (Web, Android, iOS)'),
                  const SizedBox(height: 4),
                  const Text('Designed for generational handloom textile preservation.'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
