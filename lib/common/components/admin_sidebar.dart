import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class NavItemData {
  final String title;
  final IconData icon;
  final String route;
  final bool requiresSuperAdmin;

  const NavItemData({
    required this.title,
    required this.icon,
    required this.route,
    this.requiresSuperAdmin = false,
  });
}

class AdminSidebar extends StatelessWidget {
  final bool isCollapsed;
  final VoidCallback onToggleCollapse;
  final VoidCallback onLogout;
  final bool isSuperAdmin;

  const AdminSidebar({
    super.key,
    required this.isCollapsed,
    required this.onToggleCollapse,
    required this.onLogout,
    this.isSuperAdmin = true,
  });

  static const List<NavItemData> navItems = [
    NavItemData(
      title: 'Dashboard',
      icon: Icons.dashboard_outlined,
      route: '/admin/dashboard',
    ),
    NavItemData(
      title: 'Banner Management',
      icon: Icons.view_carousel_outlined,
      route: '/admin/banners',
    ),
    NavItemData(
      title: 'Category Management',
      icon: Icons.category_outlined,
      route: '/admin/categories',
    ),
    NavItemData(
      title: 'Product Management',
      icon: Icons.inventory_2_outlined,
      route: '/admin/products',
    ),
    NavItemData(
      title: 'Traceability Management',
      icon: Icons.verified_outlined,
      route: '/admin/traceability',
    ),
    NavItemData(
      title: 'Customer Management',
      icon: Icons.people_outline_rounded,
      route: '/admin/customers',
    ),
    NavItemData(
      title: 'Order Management',
      icon: Icons.shopping_bag_outlined,
      route: '/admin/orders',
    ),
    NavItemData(
      title: 'Payment Management',
      icon: Icons.payments_outlined,
      route: '/admin/payments',
    ),
    NavItemData(
      title: 'Delivery Management',
      icon: Icons.local_shipping_outlined,
      route: '/admin/deliveries',
    ),
    NavItemData(
      title: 'Staff Management',
      icon: Icons.admin_panel_settings_outlined,
      route: '/admin/admin-users',
      requiresSuperAdmin: true,
    ),
    NavItemData(
      title: 'Store Settings',
      icon: Icons.settings_outlined,
      route: '/admin/settings',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final currentRoute = GoRouterState.of(context).uri.toString();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      width: isCollapsed ? 76 : 260,
      decoration: const BoxDecoration(
        color: AppColors.sidebarBackground,
        border: Border(
          right: BorderSide(color: AppColors.sidebarBorder, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand Header
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            alignment: Alignment.centerLeft,
            decoration: const BoxDecoration(
              border: Border(
                bottom: BorderSide(color: AppColors.sidebarDivider, width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppColors.earthBrown,
                    borderRadius: AppSpacing.roundedSm,
                  ),
                  child: Center(
                    child: Text(
                      'KKV',
                      style: AppTypography.labelLarge.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ),
                if (!isCollapsed) ...[
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KKV COTTON',
                          style: AppTypography.labelLarge.copyWith(
                            color: AppColors.cottonWhite,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.0,
                          ),
                          maxLines: 1,
                        ),
                        Text(
                          'Admin Portal',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.naturalBeige.withValues(alpha: 0.8),
                          ),
                          maxLines: 1,
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Navigation Links
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm, horizontal: 8),
              children: [
                for (final item in navItems)
                  if (!item.requiresSuperAdmin || isSuperAdmin)
                    _SidebarTile(
                      item: item,
                      isActive: currentRoute.startsWith(item.route),
                      isCollapsed: isCollapsed,
                      onTap: () {
                        if (currentRoute != item.route) {
                          context.go(item.route);
                        }
                      },
                    ),
              ],
            ),
          ),

          const Divider(color: AppColors.sidebarDivider, height: 1),

          // Logout Action
          Padding(
            padding: const EdgeInsets.all(8),
            child: InkWell(
              onTap: onLogout,
              borderRadius: AppSpacing.roundedMd,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  borderRadius: AppSpacing.roundedMd,
                ),
                child: Row(
                  children: [
                    const Icon(Icons.logout_rounded, size: 20, color: AppColors.sidebarLogout),
                    if (!isCollapsed) ...[
                      const SizedBox(width: AppSpacing.md),
                      Text(
                        'Logout',
                        style: AppTypography.labelLarge.copyWith(
                          color: AppColors.sidebarLogout,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarTile extends StatelessWidget {
  final NavItemData item;
  final bool isActive;
  final bool isCollapsed;
  final VoidCallback onTap;

  const _SidebarTile({
    required this.item,
    required this.isActive,
    required this.isCollapsed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = AppColors.earthBrown.withValues(alpha: 0.9);
    final hoverBg = AppColors.sidebarHover;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Tooltip(
        message: isCollapsed ? item.title : '',
        waitDuration: const Duration(milliseconds: 400),
        child: InkWell(
          onTap: onTap,
          borderRadius: AppSpacing.roundedMd,
          hoverColor: hoverBg,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: isCollapsed ? 12 : 14,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: isActive ? activeBg : Colors.transparent,
              borderRadius: AppSpacing.roundedMd,
            ),
            child: Row(
              mainAxisAlignment: isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
              children: [
                Icon(
                  item.icon,
                  size: 20,
                  color: isActive ? AppColors.cottonWhite : AppColors.sidebarIconMuted,
                ),
                if (!isCollapsed) ...[
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Text(
                      item.title,
                      style: AppTypography.bodyMedium.copyWith(
                        color: isActive ? AppColors.cottonWhite : AppColors.sidebarTextMuted,
                        fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
