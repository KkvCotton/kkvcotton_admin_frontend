import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class AdminHeader extends StatelessWidget {
  final VoidCallback onToggleSidebar;
  final String title;
  final String? subtitle;
  final List<String> breadcrumbs;
  final String adminName;
  final String adminRole;
  final VoidCallback onLogout;

  const AdminHeader({
    super.key,
    required this.onToggleSidebar,
    required this.title,
    this.subtitle,
    this.breadcrumbs = const [],
    required this.adminName,
    required this.adminRole,
    required this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = AppSpacing.isMobile(context);

    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          bottom: BorderSide(color: AppColors.divider, width: 1),
        ),
      ),
      child: Row(
        children: [
          // Sidebar Toggle Button
          IconButton(
            icon: const Icon(Icons.menu, color: AppColors.deepCharcoal),
            onPressed: onToggleSidebar,
            tooltip: 'Toggle Navigation',
          ),
          const SizedBox(width: AppSpacing.sm),

          // Breadcrumbs & Title
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (breadcrumbs.isNotEmpty && !isMobile) ...[
                  Row(
                    children: [
                      for (int i = 0; i < breadcrumbs.length; i++) ...[
                        Text(
                          breadcrumbs[i],
                          style: AppTypography.labelSmall.copyWith(
                            color: i == breadcrumbs.length - 1
                                ? AppColors.earthBrown
                                : AppColors.textTertiary,
                            fontWeight: i == breadcrumbs.length - 1
                                ? FontWeight.w600
                                : FontWeight.w400,
                          ),
                        ),
                        if (i < breadcrumbs.length - 1)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 4),
                            child: Icon(Icons.chevron_right, size: 14, color: AppColors.textTertiary),
                          ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 2),
                ],
                Text(
                  title,
                  style: isMobile ? AppTypography.titleMedium : AppTypography.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),

          // Server environment indicator
          if (!isMobile) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: AppSpacing.roundedSm,
                border: Border.all(color: AppColors.naturalBeige, width: 1),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: AppColors.success,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'API: ${Uri.parse(AppConfig.apiBaseUrl).host}',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
          ],

          // Admin Profile Dropdown
          PopupMenuButton<String>(
            tooltip: 'Admin Account',
            offset: const Offset(0, 48),
            shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
            onSelected: (value) {
              if (value == 'settings') {
                context.go('/settings');
              } else if (value == 'logout') {
                onLogout();
              }
            },
            itemBuilder: (ctx) => [
              PopupMenuItem(
                enabled: false,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      adminName,
                      style: AppTypography.labelLarge.copyWith(color: AppColors.textPrimary),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      adminRole,
                      style: AppTypography.labelSmall.copyWith(color: AppColors.earthBrown),
                    ),
                    const Divider(height: 16),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'settings',
                child: Row(
                  children: [
                    const Icon(Icons.settings_outlined, size: 18, color: AppColors.textSecondary),
                    const SizedBox(width: AppSpacing.sm),
                    Text('Settings & Profile', style: AppTypography.bodyMedium),
                  ],
                ),
              ),
              PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    const Icon(Icons.logout_rounded, size: 18, color: AppColors.error),
                    const SizedBox(width: AppSpacing.sm),
                    Text('Sign Out', style: AppTypography.bodyMedium.copyWith(color: AppColors.error)),
                  ],
                ),
              ),
            ],
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                borderRadius: AppSpacing.roundedMd,
                border: Border.all(color: AppColors.border, width: 1),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: AppColors.earthBrown,
                    child: Text(
                      adminName.isNotEmpty ? adminName[0].toUpperCase() : 'A',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (!isMobile) ...[
                    const SizedBox(width: AppSpacing.sm),
                    Text(
                      adminName,
                      style: AppTypography.labelMedium.copyWith(color: AppColors.textPrimary),
                    ),
                    const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary, size: 18),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
