import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class CustomerFooter extends ConsumerWidget {
  const CustomerFooter({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isMobile = ResponsiveLayout.isMobile(context);
    final auth = ref.watch(customerAuthProvider);

    final shopLinks = [
      _FooterLink(label: 'All Categories', onTap: () => context.push('/categories')),
      _FooterLink(label: 'All Products', onTap: () => context.push('/products')),
      _FooterLink(label: 'Wishlist', onTap: () => context.push('/wishlist')),
      _FooterLink(label: 'Shopping Cart', onTap: () => context.push('/cart')),
    ];

    final transparencyLinks = [
      _FooterLink(
        label: 'Cotton Traceability',
        onTap: () => context.push('/traceability'),
      ),
      _FooterLink(
        label: 'Notifications',
        onTap: () => context.push('/notifications'),
      ),
      _FooterLink(
        label: 'Customer Support',
        onTap: () => context.push('/support'),
      ),
    ];

    final accountLinks = [
      _FooterLink(label: 'My Orders', onTap: () => context.push('/my-orders')),
      _FooterLink(label: 'My Profile', onTap: () => context.push('/profile')),
      _FooterLink(
        label: 'Saved Addresses',
        onTap: () => context.push('/addresses'),
      ),
      _FooterLink(
        label: auth.isAuthenticated ? 'Sign Out' : 'Sign In',
        onTap: () {
          if (auth.isAuthenticated) {
            ref.read(customerAuthProvider.notifier).logout();
          } else {
            context.push('/login');
          }
        },
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: AppColors.warmCream.withValues(alpha: 0.45),
        border: const Border(
          top: BorderSide(color: AppColors.borderSubtle, width: 1),
        ),
      ),
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? AppSpacing.xl : AppSpacing.xxl,
        horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
      ),
      child: ResponsiveContainer(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isMobile) ...[
              const _BrandInfo(),
              const SizedBox(height: AppSpacing.lg),
              _FooterColumn(title: 'Shop', links: shopLinks),
              const SizedBox(height: AppSpacing.md),
              _FooterColumn(title: 'Transparency', links: transparencyLinks),
              const SizedBox(height: AppSpacing.md),
              _FooterColumn(title: 'Account', links: accountLinks),
            ] else
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Expanded(flex: 32, child: _BrandInfo()),
                  const SizedBox(width: AppSpacing.xl),
                  Expanded(
                    flex: 22,
                    child: _FooterColumn(title: 'Shop', links: shopLinks),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    flex: 24,
                    child: _FooterColumn(
                      title: 'Transparency',
                      links: transparencyLinks,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    flex: 22,
                    child: _FooterColumn(title: 'Account', links: accountLinks),
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.xl),
            const Divider(color: AppColors.divider),
            const SizedBox(height: AppSpacing.md),
            Text(
              '© ${DateTime.now().year} KKV Cotton Textiles Pvt. Ltd. · Coimbatore, Tamil Nadu',
              textAlign: TextAlign.center,
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BrandInfo extends StatelessWidget {
  const _BrandInfo();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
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
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Text(
            '100% traceable organic cotton textiles woven in Coimbatore and Pollachi, Tamil Nadu.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _FooterLink {
  final String label;
  final VoidCallback onTap;

  const _FooterLink({required this.label, required this.onTap});
}

class _FooterColumn extends StatelessWidget {
  final String title;
  final List<_FooterLink> links;

  const _FooterColumn({required this.title, required this.links});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.titleLarge.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final link in links)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: InkWell(
              onTap: link.onTap,
              borderRadius: AppSpacing.roundedSm,
              child: Text(
                link.label,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
