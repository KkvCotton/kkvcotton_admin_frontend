import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';

class CustomerDrawer extends ConsumerWidget {
  const CustomerDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(customerAuthProvider);

    return Drawer(
      backgroundColor: AppColors.surface,
      child: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: AppColors.warmCream,
                border: Border(
                  bottom: BorderSide(color: AppColors.borderSubtle),
                ),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: AppColors.naturalBeige,
                    child: const Icon(Icons.spa, color: AppColors.earthBrown, size: 28),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KKV COTTON',
                          style: AppTypography.titleMedium.copyWith(
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                        Text(
                          auth.isAuthenticated
                              ? (auth.customerName ?? 'Customer')
                              : 'Welcome to Pure Handloom',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Navigation List
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 8),
                children: [
                  _DrawerItem(
                    icon: Icons.home_outlined,
                    label: 'Home',
                    onTap: () {
                      Navigator.pop(context);
                      context.go('/');
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.shopping_bag_outlined,
                    label: 'All Products',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/products');
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.grid_view,
                    label: 'Categories',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/categories');
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.verified_outlined,
                    label: 'Traceability',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/traceability');
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.favorite_border,
                    label: 'Wishlist',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/wishlist');
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.shopping_cart_outlined,
                    label: 'Shopping Cart',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/cart');
                    },
                  ),
                  const Divider(color: AppColors.borderSubtle),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Text(
                      'MY ACCOUNT',
                      style: TextStyle(
                        fontSize: 11,
                        letterSpacing: 1.0,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ),
                  if (auth.isAuthenticated) ...[
                    _DrawerItem(
                      icon: Icons.receipt_long_outlined,
                      label: 'My Orders',
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/my-orders');
                      },
                    ),
                    _DrawerItem(
                      icon: Icons.location_on_outlined,
                      label: 'Saved Addresses',
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/addresses');
                      },
                    ),
                    _DrawerItem(
                      icon: Icons.person_outline,
                      label: 'Profile Settings',
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/profile');
                      },
                    ),
                  ] else ...[
                    _DrawerItem(
                      icon: Icons.login,
                      label: 'Sign In / Register',
                      onTap: () {
                        Navigator.pop(context);
                        context.push('/login');
                      },
                    ),
                  ],
                  const Divider(color: AppColors.borderSubtle),
                  _DrawerItem(
                    icon: Icons.headset_mic_outlined,
                    label: 'Help & Customer Support',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/support');
                    },
                  ),
                  _DrawerItem(
                    icon: Icons.settings_outlined,
                    label: 'App Settings',
                    onTap: () {
                      Navigator.pop(context);
                      context.push('/settings');
                    },
                  ),
                ],
              ),
            ),

            // Footer Sign Out if Authenticated
            if (auth.isAuthenticated)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ref.read(customerAuthProvider.notifier).logout();
                      Navigator.pop(context);
                    },
                    icon: const Icon(Icons.logout, color: Colors.red, size: 18),
                    label: const Text('Sign Out', style: TextStyle(color: Colors.red)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusMedium,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _DrawerItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _DrawerItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: AppColors.deepCharcoal, size: 22),
      title: Text(
        label,
        style: AppTypography.bodyMedium.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
        ),
      ),
      dense: true,
      onTap: onTap,
    );
  }
}
