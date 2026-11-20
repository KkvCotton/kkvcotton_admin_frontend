import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';

class CustomerSupportView extends StatelessWidget {
  const CustomerSupportView({super.key});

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
              'HELP CENTER & WEAVER CARE',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.earthBrown,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.2,
              ),
            ),
            Text(
              'Customer Support & FAQs',
              style: (isMobile
                      ? AppTypography.headlineSmall
                      : AppTypography.headlineMedium)
                  .copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.deepCharcoal,
              ),
            ),
            const SizedBox(height: 24),

            // Quick Contact Cards
            Row(
              children: [
                Expanded(
                  child: _buildContactCard(
                    icon: Icons.chat_bubble_outline,
                    title: 'WhatsApp Concierge',
                    subtitle: '+91 94433 00000',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildContactCard(
                    icon: Icons.mail_outline,
                    title: 'Email Artisan Desk',
                    subtitle: 'care@kkvcotton.com',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 36),

            Text(
              'Frequently Asked Questions',
              style: AppTypography.titleLarge.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 16),

            _buildFaq(
              'How do I care for 100% pure cotton handloom sarees?',
              'We recommend gentle hand wash with cold water and mild detergent for the first few washes. Avoid direct harsh sunlight when drying. Medium iron with light water spray enhances the crisp natural handloom texture.',
            ),
            _buildFaq(
              'What does "80s count" combed cotton mean?',
              'Yarn count measures the fineness of the cotton thread. 80s count indicates a remarkably fine, lightweight and high-density weave that delivers exceptional breathability and soft luxurious drape compared to coarser cottons.',
            ),
            _buildFaq(
              'What is the standard delivery timeline across India?',
              'Orders are quality inspected, packed in cotton muslin covers, and dispatched within 24 hours from our Tamil Nadu weaving hub. Express delivery takes 3 to 5 business days across metros and Tier 1/2 cities.',
            ),
            _buildFaq(
              'What payment modes are supported?',
              'We accept all major UPI apps (Google Pay, PhonePe, Paytm), Credit & Debit cards, and Netbanking via Razorpay encrypted payment gateway, as well as Cash on Delivery.',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContactCard({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.earthBrown, size: 28),
          const SizedBox(height: 12),
          Text(title, style: AppTypography.titleSmall.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle, style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary)),
        ],
      ),
    );
  }

  Widget _buildFaq(String question, String answer) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppDimensions.borderRadiusMedium,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: ExpansionTile(
        title: Text(
          question,
          style: AppTypography.titleSmall.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepCharcoal,
          ),
        ),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(
            answer,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
