import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_data_table.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/data/models/banner_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/presentation/providers/banner_provider.dart';

class BannersView extends ConsumerWidget {
  const BannersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final bannersAsync = ref.watch(bannersListProvider);
    final filter = ref.watch(bannerFilterProvider);

    return AdminLayout(
      title: 'Banner Management',
      subtitle: 'Manage promotional hero banners, sale announcements, and textile campaign creatives',
      breadcrumbs: const ['KKV Cotton', 'Marketing', 'Banners'],
      primaryAction: AppButton(
        text: 'Add New Banner',
        icon: Icons.add,
        onPressed: () => context.go('/admin/banners/new'),
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: bannersAsync.when(
        loading: () => AppDataTable<BannerModel>(
          columnWidths: const {
            0: FlexColumnWidth(2.8),
            1: IntrinsicColumnWidth(),
            2: FlexColumnWidth(1.8),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: const [],
          isLoading: true,
          tableTitle: 'Promotional Banners',
        ),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(bannersListProvider),
        ),
        data: (pagedData) => AppDataTable<BannerModel>(
          tableTitle: 'Promotional Banners',
          searchWidget: AppSearchField(
            hint: 'Search by title...',
            initialValue: filter.search,
            width: 260,
            onSearch: (val) {
              ref.read(bannerFilterProvider.notifier).state = filter.copyWith(search: val, page: 0);
            },
          ),
          columnWidths: const {
            0: FlexColumnWidth(2.8),
            1: IntrinsicColumnWidth(),
            2: FlexColumnWidth(1.8),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: [
            for (final banner in pagedData.content)
              _buildRow(context, ref, banner),
          ],
          currentPage: pagedData.page,
          totalPages: pagedData.totalPages,
          totalElements: pagedData.totalElements,
          pageSize: pagedData.size,
          onPageChanged: (newPage) {
            ref.read(bannerFilterProvider.notifier).state = filter.copyWith(page: newPage);
          },
          emptyTitle: 'No Banners Configured',
          emptyMessage: 'No promotional banners have been created yet. Launch your first marketing banner.',
          emptyActionLabel: 'Add New Banner',
          onEmptyAction: () => context.go('/admin/banners/new'),
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return const [
      DataColumn(label: Text('Banner')),
      DataColumn(label: Text('Position')),
      DataColumn(label: Text('Schedule')),
      DataColumn(label: Text('Display Order')),
      DataColumn(label: Text('Status')),
      DataColumn(label: Text('Actions')),
    ];
  }

  DataRow _buildRow(BuildContext context, WidgetRef ref, BannerModel banner) {
    return DataRow(
      cells: [
        // Thumbnail & Title
        DataCell(
          Row(
            children: [
              ClipRRect(
                borderRadius: AppSpacing.roundedSm,
                child: Container(
                  width: 56,
                  height: 36,
                  color: AppColors.warmCream,
                  child: banner.desktopImageUrl.isNotEmpty
                      ? Image.network(
                          banner.desktopImageUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) => const Icon(
                            Icons.broken_image_outlined,
                            size: 20,
                            color: AppColors.textTertiary,
                          ),
                        )
                      : const Icon(Icons.image_outlined, color: AppColors.textTertiary),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Tooltip(
                      message: banner.title,
                      child: Text(
                        banner.title,
                        style: AppTypography.tableCellBold,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (banner.subtitle != null)
                      Text(
                        banner.subtitle!,
                        style: AppTypography.caption,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Position
        DataCell(
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppSpacing.roundedSm,
              border: Border.all(color: AppColors.border, width: 1),
            ),
            child: Text(
              banner.displayPosition,
              style: AppTypography.labelSmall.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ),

        // Schedule
        DataCell(
          Text(
            banner.startDate != null
                ? '${DateFormatter.formatShortDate(banner.startDate)} - ${DateFormatter.formatShortDate(banner.endDate)}'
                : 'Always active',
            style: AppTypography.tableCellSecondary,
          ),
        ),

        // Display Order
        DataCell(
          Text('#${banner.displayOrder}', style: AppTypography.tableCellBold),
        ),

        // Status
        DataCell(AppStatusBadge.active(banner.active)),

        // Actions
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.textSecondary),
                tooltip: 'Edit Banner',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () => context.go('/admin/banners/${banner.id}/edit'),
              ),
              IconButton(
                icon: Icon(
                  banner.active ? Icons.toggle_on : Icons.toggle_off,
                  size: 24,
                  color: banner.active ? AppColors.success : AppColors.textTertiary,
                ),
                tooltip: banner.active ? 'Deactivate' : 'Activate',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () async {
                  final repo = ref.read(bannerRepositoryProvider);
                  try {
                    await repo.toggleBannerStatus(banner.id, !banner.active);
                    ref.invalidate(bannersListProvider);
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Failed to update status: $e')),
                      );
                    }
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, size: 18, color: AppColors.error),
                tooltip: 'Delete Banner',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () async {
                  final confirmed = await AppConfirmationDialog.show(
                    context,
                    title: 'Delete Banner',
                    message: 'Are you sure you want to delete banner "${banner.title}"? This action cannot be undone.',
                    confirmLabel: 'Delete',
                    isDestructive: true,
                  );

                  if (confirmed == true && context.mounted) {
                    final repo = ref.read(bannerRepositoryProvider);
                    try {
                      await repo.deleteBanner(banner.id);
                      ref.invalidate(bannersListProvider);
                    } catch (e) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('Delete failed: $e')),
                        );
                      }
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
