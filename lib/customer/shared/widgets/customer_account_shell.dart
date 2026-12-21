import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

enum CustomerAccountSection {
  profile,
  orders,
  addresses,
  wishlist,
  settings,
}

class CustomerAccountShell extends ConsumerWidget {
  final CustomerAccountSection activeSection;
  final Widget child;

  const CustomerAccountShell({
    super.key,
    required this.activeSection,
    required this.child,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(customerAuthProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = ResponsiveLayout.isMobile(context);
    final showSidebar = screenWidth >= 900;

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: AppSpacing.xl,
        ),
        child: showSidebar
            ? Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 240,
                    child: _AccountSidebarCard(
                      activeSection: activeSection,
                      isAuthenticated: auth.isAuthenticated,
                      onSignOut: () async {
                        await ref.read(customerAuthProvider.notifier).logout();
                        if (context.mounted) context.go('/');
                      },
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(child: child),
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _MobileAccountNavStrip(activeSection: activeSection),
                  const SizedBox(height: AppSpacing.lg),
                  child,
                ],
              ),
      ),
    );
  }
}

class _NavItemSpec {
  final CustomerAccountSection section;
  final String label;
  final IconData icon;
  final String route;

  const _NavItemSpec({
    required this.section,
    required this.label,
    required this.icon,
    required this.route,
  });
}

const List<_NavItemSpec> _accountNavItems = [
  _NavItemSpec(
    section: CustomerAccountSection.profile,
    label: 'My Profile',
    icon: Icons.person_outline,
    route: '/profile',
  ),
  _NavItemSpec(
    section: CustomerAccountSection.orders,
    label: 'My Orders',
    icon: Icons.inventory_2_outlined,
    route: '/my-orders',
  ),
  _NavItemSpec(
    section: CustomerAccountSection.addresses,
    label: 'Saved Addresses',
    icon: Icons.location_on_outlined,
    route: '/addresses',
  ),
  _NavItemSpec(
    section: CustomerAccountSection.wishlist,
    label: 'Wishlist',
    icon: Icons.favorite_border,
    route: '/wishlist',
  ),
  _NavItemSpec(
    section: CustomerAccountSection.settings,
    label: 'Account Settings',
    icon: Icons.settings_outlined,
    route: '/settings',
  ),
];

class _AccountSidebarCard extends StatelessWidget {
  final CustomerAccountSection activeSection;
  final bool isAuthenticated;
  final VoidCallback onSignOut;

  const _AccountSidebarCard({
    required this.activeSection,
    required this.isAuthenticated,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedXl,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Text(
              'CUSTOMER ACCOUNT',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textTertiary,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.9,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          for (final item in _accountNavItems) ...[
            _SidebarNavButton(
              icon: item.icon,
              label: item.label,
              selected: item.section == activeSection,
              onTap: () => context.go(item.route),
            ),
            const SizedBox(height: 2),
          ],
          const Divider(height: AppSpacing.lg, color: AppColors.divider),
          if (isAuthenticated)
            InkWell(
              onTap: onSignOut,
              borderRadius: AppSpacing.roundedMd,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.logout,
                      size: 17,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Sign Out',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            InkWell(
              onTap: () => context.push('/login'),
              borderRadius: AppSpacing.roundedMd,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm + 2,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.login,
                      size: 17,
                      color: AppColors.earthBrownDark,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      'Sign In',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.earthBrownDark,
                        fontWeight: FontWeight.w600,
                      ),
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

class _SidebarNavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _SidebarNavButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.earthBrownDark : Colors.transparent,
      borderRadius: AppSpacing.roundedMd,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm + 4,
            vertical: 10,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                size: 17,
                color: selected
                    ? AppColors.cottonWhite
                    : AppColors.textSecondary,
              ),
              const SizedBox(width: AppSpacing.sm + 2),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.labelLarge.copyWith(
                    color: selected
                        ? AppColors.cottonWhite
                        : AppColors.deepCharcoal,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MobileAccountNavStrip extends StatelessWidget {
  final CustomerAccountSection activeSection;

  const _MobileAccountNavStrip({required this.activeSection});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final item in _accountNavItems) ...[
            InkWell(
              onTap: () => context.go(item.route),
              borderRadius: BorderRadius.circular(20),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: item.section == activeSection
                      ? AppColors.earthBrownDark
                      : AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: item.section == activeSection
                        ? AppColors.earthBrownDark
                        : AppColors.border,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      item.icon,
                      size: 15,
                      color: item.section == activeSection
                          ? AppColors.cottonWhite
                          : AppColors.deepCharcoal,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      item.label,
                      style: AppTypography.labelSmall.copyWith(
                        color: item.section == activeSection
                            ? AppColors.cottonWhite
                            : AppColors.deepCharcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ],
      ),
    );
  }
}
