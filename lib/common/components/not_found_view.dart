import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class NotFoundView extends StatelessWidget {
  final bool isAdminRoute;

  const NotFoundView({
    super.key,
    this.isAdminRoute = true,
  });

  void _handleReturnHome(BuildContext context) {
    context.go(isAdminRoute ? '/admin/dashboard' : '/');
  }

  void _handleGoBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      _handleReturnHome(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtitleLabel = isAdminRoute ? 'Admin Console' : 'Online Store';
    final headline = isAdminRoute
        ? "We couldn't find that admin page"
        : "We couldn't find that page";
    final description = isAdminRoute
        ? 'The requested route or resource ID does not exist, or the record was permanently removed from the backend.'
        : 'The requested page or product link does not exist or may have been moved.';
    final homeLabel =
        isAdminRoute ? 'Return to Dashboard' : 'Return to Storefront';
    final footerText = isAdminRoute
        ? 'KKV Cotton Admin Console · Protected Session'
        : 'KKV Cotton · Handloom Heritage Storefront';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Top Brand Header Bar
            Container(
              height: 58,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              decoration: const BoxDecoration(
                color: AppColors.surfaceCard,
                border: Border(
                  bottom: BorderSide(color: AppColors.borderSubtle, width: 1),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        decoration: const BoxDecoration(
                          color: AppColors.earthBrownDark,
                          borderRadius: AppSpacing.roundedMd,
                        ),
                        child: const Icon(
                          Icons.texture_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'KKV Cotton',
                            style: AppTypography.titleLarge.copyWith(
                              color: AppColors.deepCharcoal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            subtitleLabel,
                            style: AppTypography.captionSmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Text(
                    'HTTP 404',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),

            // Centered 404 Card
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(AppSpacing.lg),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 32,
                        vertical: 36,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceCard,
                        borderRadius: AppSpacing.roundedXl,
                        border: Border.all(color: AppColors.borderSubtle),
                        boxShadow: AppSpacing.cardShadow,
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: const BoxDecoration(
                              color: AppColors.warmCream,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.explore_off_outlined,
                              size: 26,
                              color: AppColors.deepCharcoal,
                            ),
                          ),
                          const SizedBox(height: 18),
                          Text(
                            '404 · Route Not Found',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w500,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            headline,
                            style: AppTypography.headlineMedium.copyWith(
                              color: AppColors.deepCharcoal,
                              fontWeight: FontWeight.w700,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 10),
                          Text(
                            description,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                              height: 1.55,
                            ),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 24),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isCompact = constraints.maxWidth < 360;
                              final primaryButton = ElevatedButton.icon(
                                onPressed: () => _handleReturnHome(context),
                                icon: Icon(
                                  isAdminRoute
                                      ? Icons.dashboard_outlined
                                      : Icons.storefront_outlined,
                                  size: 17,
                                ),
                                label: Text(homeLabel),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.earthBrownDark,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  minimumSize: const Size(0, 42),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                  textStyle: AppTypography.labelMedium.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppSpacing.roundedMd,
                                  ),
                                ),
                              );

                              final backButton = OutlinedButton(
                                onPressed: () => _handleGoBack(context),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: AppColors.surface,
                                  foregroundColor: AppColors.deepCharcoal,
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                  minimumSize: const Size(0, 42),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 12,
                                  ),
                                  textStyle: AppTypography.labelMedium.copyWith(
                                    color: AppColors.deepCharcoal,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppSpacing.roundedMd,
                                  ),
                                ),
                                child: const Text('Go Back'),
                              );

                              if (isCompact) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    primaryButton,
                                    const SizedBox(height: 10),
                                    backButton,
                                  ],
                                );
                              }

                              return Row(
                                children: [
                                  Expanded(child: primaryButton),
                                  const SizedBox(width: 12),
                                  Expanded(child: backButton),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // Bottom Footer Bar
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: 14,
              ),
              decoration: const BoxDecoration(
                color: AppColors.surfaceCard,
                border: Border(
                  top: BorderSide(color: AppColors.borderSubtle, width: 1),
                ),
              ),
              child: Text(
                footerText,
                style: AppTypography.captionSmall.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
