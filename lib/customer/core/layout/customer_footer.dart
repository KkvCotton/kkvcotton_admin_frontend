import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';

class CustomerFooter extends StatelessWidget {
  const CustomerFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return Container(
      color: AppColors.deepCharcoal,
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 32 : 48,
        horizontal: isMobile ? 16 : 24,
      ),
      child: ResponsiveContainer(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (isMobile) ...[
              _buildBrandColumn(context),
              const SizedBox(height: 24),
              const Divider(color: Colors.white24),
              const SizedBox(height: 16),
              _buildLinksColumn(
                context,
                title: 'COLLECTIONS',
                links: [
                  {'label': 'All Products', 'path': '/products'},
                  {'label': 'Categories', 'path': '/categories'},
                  {'label': 'Pure Cotton Sarees', 'path': '/categories/cotton-sarees'},
                  {'label': 'Traditional Dhotis', 'path': '/categories/traditional-dhotis'},
                ],
              ),
              const SizedBox(height: 20),
              _buildLinksColumn(
                context,
                title: 'CUSTOMER CARE',
                links: [
                  {'label': 'My Account', 'path': '/profile'},
                  {'label': 'My Orders', 'path': '/my-orders'},
                  {'label': 'Customer Support', 'path': '/support'},
                  {'label': 'Store Settings', 'path': '/settings'},
                ],
              ),
              const SizedBox(height: 20),
              _buildTrustColumn(),
            ] else ...[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 3, child: _buildBrandColumn(context)),
                  const SizedBox(width: 32),
                  Expanded(
                    flex: 2,
                    child: _buildLinksColumn(
                      context,
                      title: 'COLLECTIONS',
                      links: [
                        {'label': 'All Products', 'path': '/products'},
                        {'label': 'Categories', 'path': '/categories'},
                        {'label': 'Pure Cotton Sarees', 'path': '/categories/cotton-sarees'},
                        {'label': 'Traditional Dhotis', 'path': '/categories/traditional-dhotis'},
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(
                    flex: 2,
                    child: _buildLinksColumn(
                      context,
                      title: 'CUSTOMER CARE',
                      links: [
                        {'label': 'My Account', 'path': '/profile'},
                        {'label': 'Track Order', 'path': '/my-orders'},
                        {'label': 'Customer Support', 'path': '/support'},
                        {'label': 'Store Settings', 'path': '/settings'},
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),
                  Expanded(flex: 3, child: _buildTrustColumn()),
                ],
              ),
            ],

            const SizedBox(height: 36),
            const Divider(color: Colors.white12),
            const SizedBox(height: 20),

            // Bottom Copyright
            Row(
              mainAxisAlignment: isMobile
                  ? MainAxisAlignment.center
                  : MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '© ${DateTime.now().year} KKV Cotton. All Rights Reserved. 100% Pure Indian Handloom.',
                  style: AppTypography.bodySmall.copyWith(
                    color: Colors.white60,
                    fontSize: 11,
                  ),
                  textAlign: isMobile ? TextAlign.center : TextAlign.start,
                ),
                if (!isMobile)
                  Text(
                    'Handcrafted with Pride in Tamil Nadu',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.naturalBeige,
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: AppDimensions.borderRadiusSmall,
              ),
              child: const Icon(Icons.spa, color: AppColors.earthBrown, size: 20),
            ),
            const SizedBox(width: 10),
            Text(
              'KKV COTTON',
              style: AppTypography.titleLarge.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.4,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          'Preserving generational handloom craftsmanship. We bring you 100% pure combed organic cotton sarees, traditional dhotis, and textiles directly from master weavers.',
          style: AppTypography.bodySmall.copyWith(
            color: Colors.white70,
            height: 1.6,
          ),
        ),
      ],
    );
  }

  Widget _buildLinksColumn(
    BuildContext context, {
    required String title,
    required List<Map<String, String>> links,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.labelMedium.copyWith(
            color: AppColors.naturalBeige,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        ...links.map(
          (item) => Padding(
            padding: const EdgeInsets.only(bottom: 8.0),
            child: InkWell(
              onTap: () => context.push(item['path']!),
              child: Text(
                item['label']!,
                style: AppTypography.bodySmall.copyWith(
                  color: Colors.white70,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTrustColumn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'PURITY & ASSURANCE',
          style: AppTypography.labelMedium.copyWith(
            color: AppColors.naturalBeige,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.0,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 12),
        _buildTrustItem(Icons.verified, '100% Certified Pure Cotton'),
        _buildTrustItem(Icons.local_shipping, 'Free Delivery Across India on ₹999+'),
        _buildTrustItem(Icons.lock, '100% Secure Razorpay Checkout'),
        _buildTrustItem(Icons.support_agent, 'Dedicated Weaver & Customer Support'),
      ],
    );
  }

  Widget _buildTrustItem(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        children: [
          Icon(icon, size: 16, color: AppColors.naturalBeige),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodySmall.copyWith(
                color: Colors.white70,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
