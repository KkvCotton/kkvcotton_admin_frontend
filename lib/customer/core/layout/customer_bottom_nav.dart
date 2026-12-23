import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/customer/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_search_overlay.dart';

class CustomerBottomNav extends ConsumerWidget {
  const CustomerBottomNav({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final location = GoRouterState.of(context).matchedLocation;
    final wishlist = ref.watch(wishlistProvider);
    final auth = ref.watch(customerAuthProvider);

    int currentIndex = 0;
    if (location.startsWith('/categories')) {
      currentIndex = 1;
    } else if (location.startsWith('/search')) {
      currentIndex = 2;
    } else if (location.startsWith('/wishlist')) {
      currentIndex = 3;
    } else if (location.startsWith('/profile') ||
        location.startsWith('/login') ||
        location.startsWith('/register') ||
        location.startsWith('/my-orders') ||
        location.startsWith('/addresses') ||
        location.startsWith('/settings')) {
      currentIndex = 4;
    }

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        border: const Border(
          top: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: NavigationBar(
        selectedIndex: currentIndex,
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: AppColors.warmCream,
        height: 64,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        onDestinationSelected: (index) {
          switch (index) {
            case 0:
              context.go('/');
              break;
            case 1:
              context.go('/categories');
              break;
            case 2:
              showCustomerSearchOverlay(context);
              break;
            case 3:
              context.go('/wishlist');
              break;
            case 4:
              if (auth.isAuthenticated) {
                context.go('/profile');
              } else {
                context.go('/login');
              }
              break;
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined, color: AppColors.textSecondary),
            selectedIcon: const Icon(Icons.home, color: AppColors.earthBrown),
            label: 'Home',
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view_outlined, color: AppColors.textSecondary),
            selectedIcon: const Icon(Icons.grid_view, color: AppColors.earthBrown),
            label: 'Categories',
          ),
          NavigationDestination(
            icon: const Icon(Icons.search, color: AppColors.textSecondary),
            selectedIcon: const Icon(Icons.search, color: AppColors.earthBrown),
            label: 'Search',
          ),
          NavigationDestination(
            icon: Badge(
              isLabelVisible: wishlist.isNotEmpty,
              label: Text('${wishlist.length}'),
              backgroundColor: AppColors.earthBrown,
              child: const Icon(Icons.favorite_border, color: AppColors.textSecondary),
            ),
            selectedIcon: Badge(
              isLabelVisible: wishlist.isNotEmpty,
              label: Text('${wishlist.length}'),
              backgroundColor: AppColors.earthBrown,
              child: const Icon(Icons.favorite, color: AppColors.earthBrown),
            ),
            label: 'Wishlist',
          ),
          NavigationDestination(
            icon: const Icon(Icons.person_outline, color: AppColors.textSecondary),
            selectedIcon: const Icon(Icons.person, color: AppColors.earthBrown),
            label: auth.isAuthenticated ? 'Account' : 'Sign In',
          ),
        ],
      ),
    );
  }
}
