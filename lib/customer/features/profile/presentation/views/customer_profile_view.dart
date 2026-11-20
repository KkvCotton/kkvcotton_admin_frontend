import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';

class CustomerProfileView extends ConsumerWidget {
  const CustomerProfileView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(customerAuthProvider);
    final isMobile = ResponsiveLayout.isMobile(context);

    if (!auth.isAuthenticated) {
      return CustomerScaffold(
        body: ResponsiveContainer(
          padding: const EdgeInsets.symmetric(vertical: 60),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 440),
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.warmCream,
                    child: const Icon(Icons.person_outline, size: 40, color: AppColors.earthBrown),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Welcome to KKV Cotton',
                    style: AppTypography.headlineSmall.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sign in or create an account to view your profile, manage orders, and save delivery addresses.',
                    style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => context.push('/login'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.earthBrown,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Sign In'),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () => context.push('/register'),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.earthBrown),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text('Register New Account', style: TextStyle(color: AppColors.earthBrown)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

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
              'ACCOUNT OVERVIEW',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.earthBrown,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'My Profile',
              style: (isMobile
                      ? AppTypography.headlineSmall
                      : AppTypography.headlineMedium)
                  .copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.deepCharcoal,
              ),
            ),
            const SizedBox(height: 24),

            // Profile Card
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 36,
                    backgroundColor: AppColors.warmCream,
                    child: Text(
                      (auth.customerName?.isNotEmpty == true ? auth.customerName![0] : 'U').toUpperCase(),
                      style: AppTypography.headlineMedium.copyWith(
                        color: AppColors.earthBrown,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          auth.customerName ?? 'Customer',
                          style: AppTypography.titleLarge.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.deepCharcoal,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          auth.customerEmail ?? '',
                          style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                        ),
                        if (auth.customerPhone?.isNotEmpty == true) ...[
                          const SizedBox(height: 2),
                          Text(
                            auth.customerPhone!,
                            style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Action Tiles
            _buildTile(
              context,
              icon: Icons.receipt_long_outlined,
              title: 'My Orders',
              subtitle: 'Track current shipments and view purchase history',
              path: '/my-orders',
            ),
            _buildTile(
              context,
              icon: Icons.location_on_outlined,
              title: 'Saved Delivery Addresses',
              subtitle: 'Manage your home and work delivery locations',
              path: '/addresses',
            ),
            _buildTile(
              context,
              icon: Icons.favorite_border,
              title: 'Wishlist & Favorites',
              subtitle: 'View handloom sarees and dhotis you have saved',
              path: '/wishlist',
            ),
            _buildTile(
              context,
              icon: Icons.notifications_none,
              title: 'Order Notifications',
              subtitle: 'Stay updated on dispatch and special weaving drops',
              path: '/notifications',
            ),
            _buildTile(
              context,
              icon: Icons.headset_mic_outlined,
              title: 'Help & Customer Support',
              subtitle: 'Fabric care questions, FAQs, and WhatsApp support',
              path: '/support',
            ),
            _buildTile(
              context,
              icon: Icons.settings_outlined,
              title: 'Store Settings',
              subtitle: 'Application theme, preferences, and account controls',
              path: '/settings',
            ),

            const SizedBox(height: 32),

            // Sign out
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => ref.read(customerAuthProvider.notifier).logout(),
                icon: const Icon(Icons.logout, color: Colors.red),
                label: const Text('Sign Out', style: TextStyle(color: Colors.red)),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.redAccent),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusMedium,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String path,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppDimensions.borderRadiusMedium,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: ListTile(
        leading: Icon(icon, color: AppColors.earthBrown),
        title: Text(
          title,
          style: AppTypography.titleSmall.copyWith(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(
          subtitle,
          style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
        ),
        trailing: const Icon(Icons.chevron_right, size: 20, color: AppColors.textTertiary),
        onTap: () => context.push(path),
      ),
    );
  }
}
