import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/providers/cart_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_search_overlay.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class CustomerHeader extends ConsumerWidget implements PreferredSizeWidget {
  const CustomerHeader({super.key});

  @override
  Size get preferredSize =>
      const Size.fromHeight(AppDimensions.desktopHeaderHeight);

  String _formatShortName(String? rawName) {
    final trimmed = rawName?.trim() ?? '';
    if (trimmed.isEmpty) return 'Account';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) return parts.first;
    return '${parts.first} ${parts.last[0].toUpperCase()}.';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final cart = ref.watch(cartProvider);
    final wishlist = ref.watch(wishlistProvider);
    final auth = ref.watch(customerAuthProvider);

    if (!isDesktop) {
      return AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        titleSpacing: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: AppColors.borderSubtle),
        ),
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu, color: AppColors.deepCharcoal),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: InkWell(
          onTap: () => context.go('/'),
          borderRadius: AppSpacing.roundedSm,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: AppColors.earthBrownDark,
                  borderRadius: AppSpacing.roundedSm,
                ),
                child: const Icon(
                  Icons.spa_outlined,
                  size: 16,
                  color: AppColors.cottonWhite,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                'KKV Cotton',
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
              ),
            ],
          ),
        ),
        actions: [
          _HeaderIconAction(
            icon: Icons.search,
            tooltip: 'Search',
            onTap: () => showCustomerSearchOverlay(context),
          ),
          const SizedBox(width: AppSpacing.xs),
          _HeaderIconAction(
            icon: Icons.shopping_bag_outlined,
            tooltip: 'Cart',
            badgeCount: cart.itemCount,
            onTap: () => context.push('/cart'),
          ),
          const SizedBox(width: AppSpacing.sm),
        ],
      );
    }

    return Container(
      height: AppDimensions.desktopHeaderHeight,
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: ResponsiveContainer(
        child: Row(
          children: [
            InkWell(
              onTap: () => context.go('/'),
              borderRadius: AppSpacing.roundedSm,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.earthBrownDark,
                      borderRadius: AppSpacing.roundedSm,
                    ),
                    child: const Icon(
                      Icons.spa_outlined,
                      size: 17,
                      color: AppColors.cottonWhite,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'KKV Cotton',
                    style: AppTypography.headlineSmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.xl),
            const Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _NavLink(label: 'Home', path: '/'),
                    SizedBox(width: AppSpacing.md),
                    _NavLink(label: 'Categories', path: '/categories'),
                    SizedBox(width: AppSpacing.md),
                    _NavLink(label: 'Products', path: '/products'),
                    SizedBox(width: AppSpacing.md),
                    _NavLink(label: 'Traceability', path: '/traceability'),
                  ],
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            _HeaderIconAction(
              icon: Icons.search,
              tooltip: 'Search products',
              onTap: () => showCustomerSearchOverlay(context),
            ),
            const SizedBox(width: AppSpacing.xs),
            _HeaderIconAction(
              icon: Icons.favorite_border,
              tooltip: 'Wishlist',
              badgeCount: wishlist.length,
              onTap: () => context.push('/wishlist'),
            ),
            const SizedBox(width: AppSpacing.xs),
            _HeaderIconAction(
              icon: Icons.notifications_none_outlined,
              tooltip: 'Notifications',
              showDot: auth.isAuthenticated,
              onTap: () => context.push('/notifications'),
            ),
            const SizedBox(width: AppSpacing.xs),
            _HeaderIconAction(
              icon: Icons.shopping_bag_outlined,
              tooltip: 'Shopping Cart',
              badgeCount: cart.itemCount,
              onTap: () => context.push('/cart'),
            ),
            const SizedBox(width: AppSpacing.sm),
            if (auth.isAuthenticated)
              PopupMenuButton<String>(
                offset: const Offset(0, 44),
                color: AppColors.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: AppSpacing.roundedMd,
                  side: const BorderSide(color: AppColors.borderSubtle),
                ),
                onSelected: (val) {
                  if (val == 'profile') context.push('/profile');
                  if (val == 'orders') context.push('/my-orders');
                  if (val == 'addresses') context.push('/addresses');
                  if (val == 'settings') context.push('/settings');
                  if (val == 'logout') {
                    ref.read(customerAuthProvider.notifier).logout();
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'profile',
                    child: Text('My Profile'),
                  ),
                  const PopupMenuItem(
                    value: 'orders',
                    child: Text('My Orders'),
                  ),
                  const PopupMenuItem(
                    value: 'addresses',
                    child: Text('Saved Addresses'),
                  ),
                  const PopupMenuItem(
                    value: 'settings',
                    child: Text('Settings'),
                  ),
                  const PopupMenuDivider(),
                  PopupMenuItem(
                    value: 'logout',
                    child: Text(
                      'Sign Out',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream.withValues(alpha: 0.65),
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 16,
                        color: AppColors.deepCharcoal,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        _formatShortName(auth.customerName),
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.deepCharcoal,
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
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream.withValues(alpha: 0.65),
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.person_outline,
                        size: 16,
                        color: AppColors.deepCharcoal,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Sign In',
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: FontWeight.w600,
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

class _HeaderIconAction extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final int badgeCount;
  final bool showDot;

  const _HeaderIconAction({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.badgeCount = 0,
    this.showDot = false,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppSpacing.roundedMd,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: AppSpacing.roundedMd,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: Icon(
                icon,
                size: 18,
                color: AppColors.deepCharcoal,
              ),
            ),
            if (badgeCount > 0)
              Positioned(
                top: -5,
                right: -5,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  decoration: const BoxDecoration(
                    color: AppColors.deepCharcoal,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badgeCount > 99 ? '99+' : '$badgeCount',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.cottonWhite,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              )
            else if (showDot)
              Positioned(
                top: 6,
                right: 7,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: AppColors.error,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  final String label;
  final String path;

  const _NavLink({required this.label, required this.path});

  @override
  Widget build(BuildContext context) {
    final currentPath = GoRouterState.of(context).matchedLocation;
    final normalizedPath = currentPath.length > 1 && currentPath.endsWith('/')
        ? currentPath.substring(0, currentPath.length - 1)
        : currentPath;
    final bool isSelected = switch (path) {
      '/' => normalizedPath == '/',
      '/categories' => normalizedPath == '/categories',
      '/products' =>
        normalizedPath.startsWith('/products') ||
            normalizedPath.startsWith('/categories/'),
      _ => normalizedPath.startsWith(path),
    };

    return InkWell(
      onTap: () => context.go(path),
      borderRadius: AppSpacing.roundedSm,
      child: Container(
        height: AppDimensions.desktopHeaderHeight,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: isSelected ? AppColors.deepCharcoal : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Text(
          label,
          style: AppTypography.titleMedium.copyWith(
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
            color: isSelected ? AppColors.deepCharcoal : AppColors.textSecondary,
          ),
        ),
      ),
    );
  }
}
