import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/providers/cart_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';

class CustomerHeader extends ConsumerWidget implements PreferredSizeWidget {
  const CustomerHeader({super.key});

  @override
  Size get preferredSize => const Size.fromHeight(AppDimensions.desktopHeaderHeight);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final cart = ref.watch(cartProvider);
    final wishlist = ref.watch(wishlistProvider);
    final auth = ref.watch(customerAuthProvider);

    if (!isDesktop) {
      // Mobile & Tablet Header
      return AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        scrolledUnderElevation: 1,
        titleSpacing: 0,
        leading: Builder(
          builder: (ctx) => IconButton(
            icon: const Icon(Icons.menu, color: AppColors.deepCharcoal),
            onPressed: () => Scaffold.of(ctx).openDrawer(),
          ),
        ),
        title: InkWell(
          onTap: () => context.go('/'),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: AppDimensions.borderRadiusSmall,
                ),
                child: const Icon(
                  Icons.spa,
                  size: 18,
                  color: AppColors.earthBrown,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'KKV COTTON',
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: AppColors.deepCharcoal,
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.search, color: AppColors.deepCharcoal),
            onPressed: () => context.push('/search'),
          ),
          _buildCartButton(context, cart.itemCount),
          const SizedBox(width: 8),
        ],
      );
    }

    // Desktop Header (1024px+)
    return Container(
      height: AppDimensions.desktopHeaderHeight,
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      child: ResponsiveContainer(
        child: Row(
          children: [
            // Brand Logo
            InkWell(
              onTap: () => context.go('/'),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: AppDimensions.borderRadiusSmall,
                    ),
                    child: const Icon(
                      Icons.spa,
                      size: 22,
                      color: AppColors.earthBrown,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'KKV COTTON',
                        style: AppTypography.headlineSmall.copyWith(
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.5,
                          color: AppColors.deepCharcoal,
                        ),
                      ),
                      Text(
                        'PURE HANDLOOM HERITAGE',
                        style: AppTypography.bodySmall.copyWith(
                          fontSize: 9,
                          letterSpacing: 1.2,
                          color: AppColors.earthBrown,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 16),

            // Navigation Links
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: const [
                      _NavLink(label: 'Home', path: '/'),
                      _NavLink(label: 'All Products', path: '/products'),
                      _NavLink(label: 'Categories', path: '/categories'),
                      _NavLink(label: 'Handloom Sarees', path: '/categories/cotton-sarees'),
                      _NavLink(label: 'Traditional Dhotis', path: '/categories/traditional-dhotis'),
                      _NavLink(label: 'Traceability', path: '/traceability'),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Desktop Search Bar
            SizedBox(
              width: MediaQuery.sizeOf(context).width >= AppDimensions.desktopBreakpoint ? 210 : 170,
              height: 40,
              child: TextField(
                onSubmitted: (query) {
                  if (query.trim().isNotEmpty) {
                    context.push('/search?q=${Uri.encodeComponent(query.trim())}');
                  }
                },
                decoration: InputDecoration(
                  hintText: 'Search pure cotton...',
                  hintStyle: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                  prefixIcon: const Icon(Icons.search, size: 18, color: AppColors.textTertiary),
                  filled: true,
                  fillColor: AppColors.warmCream.withValues(alpha: 0.5),
                  contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
                  border: OutlineInputBorder(
                    borderRadius: AppDimensions.borderRadiusMedium,
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),

            // Wishlist Button with Badge
            IconButton(
              icon: Badge(
                isLabelVisible: wishlist.isNotEmpty,
                label: Text('${wishlist.length}'),
                backgroundColor: AppColors.earthBrown,
                child: const Icon(Icons.favorite_border, color: AppColors.deepCharcoal),
              ),
              tooltip: 'Wishlist',
              onPressed: () => context.push('/wishlist'),
            ),

            // Cart Button with Badge
            _buildCartButton(context, cart.itemCount),
            const SizedBox(width: 8),

            // Account / Profile
            if (auth.isAuthenticated)
              PopupMenuButton<String>(
                offset: const Offset(0, 48),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 16,
                      backgroundColor: AppColors.warmCream,
                      child: Text(
                        (auth.customerName?.isNotEmpty == true ? auth.customerName![0] : 'U').toUpperCase(),
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.earthBrown,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 110),
                      child: Text(
                        auth.customerName ?? 'Account',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                    const Icon(Icons.arrow_drop_down, size: 18),
                  ],
                ),
                onSelected: (val) {
                  if (val == 'profile') context.push('/profile');
                  if (val == 'orders') context.push('/my-orders');
                  if (val == 'addresses') context.push('/addresses');
                  if (val == 'settings') context.push('/settings');
                  if (val == 'logout') ref.read(customerAuthProvider.notifier).logout();
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'profile', child: Text('My Profile')),
                  const PopupMenuItem(value: 'orders', child: Text('My Orders')),
                  const PopupMenuItem(value: 'addresses', child: Text('Saved Addresses')),
                  const PopupMenuItem(value: 'settings', child: Text('Settings')),
                  const PopupMenuDivider(),
                  const PopupMenuItem(value: 'logout', child: Text('Sign Out', style: TextStyle(color: Colors.red))),
                ],
              )
            else
              TextButton.icon(
                onPressed: () => context.push('/login'),
                icon: const Icon(Icons.person_outline, size: 18, color: AppColors.deepCharcoal),
                label: Text(
                  'Sign In',
                  style: AppTypography.labelMedium.copyWith(color: AppColors.deepCharcoal),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: AppColors.warmCream.withValues(alpha: 0.5),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusMedium),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCartButton(BuildContext context, int count) {
    return IconButton(
      icon: Badge(
        isLabelVisible: count > 0,
        label: Text('$count'),
        backgroundColor: AppColors.earthBrown,
        child: const Icon(Icons.shopping_bag_outlined, color: AppColors.deepCharcoal),
      ),
      tooltip: 'Shopping Cart',
      onPressed: () => context.push('/cart'),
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
    final isSelected = currentPath == path;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4.0),
      child: InkWell(
        onTap: () => context.go(path),
        borderRadius: AppDimensions.borderRadiusSmall,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected ? AppColors.earthBrown : AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}
