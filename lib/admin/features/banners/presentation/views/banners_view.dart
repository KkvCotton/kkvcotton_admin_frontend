import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/data/models/banner_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/presentation/providers/banner_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class BannersView extends ConsumerStatefulWidget {
  const BannersView({super.key});

  @override
  ConsumerState<BannersView> createState() => _BannersViewState();
}

class _BannersViewState extends ConsumerState<BannersView> {
  int _filterResetCounter = 0;
  static final DateFormat _scheduleDateFormat = DateFormat('dd MMM yyyy');

  String _formatPosition(String raw) {
    switch (raw.toUpperCase()) {
      case 'HOME_HERO':
        return 'Home Hero';
      case 'HOME_PROMO':
        return 'Home Promo';
      case 'COLLECTION_HEADER':
        return 'Category Strip';
      default:
        return raw.replaceAll('_', ' ');
    }
  }

  String _formatSchedule(BannerModel banner) {
    if (banner.startDate != null && banner.endDate != null) {
      return '${_scheduleDateFormat.format(banner.startDate!.toLocal())} – ${_scheduleDateFormat.format(banner.endDate!.toLocal())}';
    }
    if (banner.startDate != null) {
      return 'From ${_scheduleDateFormat.format(banner.startDate!.toLocal())}';
    }
    if (banner.endDate != null) {
      return 'Until ${_scheduleDateFormat.format(banner.endDate!.toLocal())}';
    }
    return 'Always active';
  }

  String _buildBannerSubtitle(BannerModel banner) {
    if (banner.redirectType.toUpperCase() == 'CATEGORY' &&
        banner.categoryName != null &&
        banner.categoryName!.trim().isNotEmpty) {
      return 'Redirects to Category: ${banner.categoryName}';
    }
    if (banner.redirectType.toUpperCase() == 'PRODUCT' &&
        banner.productName != null &&
        banner.productName!.trim().isNotEmpty) {
      return 'Redirects to Product: ${banner.productName}';
    }
    if (banner.redirectUrl != null && banner.redirectUrl!.trim().isNotEmpty) {
      return 'Redirects to: ${banner.redirectUrl}';
    }
    return banner.subtitle?.trim() ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final bannersAsync = ref.watch(bannersListProvider);
    final filter = ref.watch(bannerFilterProvider);

    return AdminLayout(
      title: 'Banner Management',
      subtitle: 'Schedule storefront hero campaigns, configure desktop and mobile imagery, and control display order.',
      breadcrumbs: const ['KKV Cotton', 'Marketing', 'Banners'],
      primaryAction: ElevatedButton.icon(
        onPressed: () => context.go('/admin/banners/new'),
        icon: const Icon(Icons.add, size: 17),
        label: const Text('Create Banner'),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.earthBrownDark,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          textStyle: AppTypography.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
        ),
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildFilterCard(filter),
          const SizedBox(height: AppSpacing.md),
          bannersAsync.when(
            loading: () => _buildCardShell(
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.xxl),
                child: LoadingIndicator(
                  message: 'Loading campaign banners from backend...',
                ),
              ),
            ),
            error: (err, _) => ErrorStateView(
              error: err,
              onRetry: () => ref.invalidate(bannersListProvider),
            ),
            data: (pagedData) =>
                _buildBannersTableCard(context, filter, pagedData),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterCard(BannerFilterState filter) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;

          final searchField = AppSearchField(
            key: ValueKey('banner-search-$_filterResetCounter'),
            hint: 'Search banners by title...',
            initialValue: filter.search,
            onSearch: (val) {
              ref.read(bannerFilterProvider.notifier).state = filter.copyWith(
                search: val,
                page: 0,
              );
            },
          );

          final positionDropdown = AppDropdown<String?>(
            value: filter.position,
            hint: 'All Positions',
            width: isWide ? 185 : null,
            isExpanded: true,
            items: const [
              DropdownMenuItem<String?>(
                value: null,
                child: Text('All Positions'),
              ),
              DropdownMenuItem<String?>(
                value: 'HOME_HERO',
                child: Text('Home Hero'),
              ),
              DropdownMenuItem<String?>(
                value: 'HOME_PROMO',
                child: Text('Home Promo'),
              ),
              DropdownMenuItem<String?>(
                value: 'COLLECTION_HEADER',
                child: Text('Category Strip'),
              ),
            ],
            onChanged: (val) {
              ref.read(bannerFilterProvider.notifier).state = filter.copyWith(
                position: val,
                clearPosition: val == null,
                page: 0,
              );
            },
          );

          final statusDropdown = AppDropdown<String?>(
            value: filter.statusFilter,
            hint: 'All Statuses',
            width: isWide ? 175 : null,
            isExpanded: true,
            items: const [
              DropdownMenuItem<String?>(
                value: null,
                child: Text('All Statuses'),
              ),
              DropdownMenuItem<String?>(value: 'ACTIVE', child: Text('Active')),
              DropdownMenuItem<String?>(
                value: 'SCHEDULED',
                child: Text('Scheduled'),
              ),
              DropdownMenuItem<String?>(
                value: 'EXPIRED',
                child: Text('Expired'),
              ),
              DropdownMenuItem<String?>(
                value: 'INACTIVE',
                child: Text('Inactive'),
              ),
            ],
            onChanged: (val) {
              ref.read(bannerFilterProvider.notifier).state = filter.copyWith(
                statusFilter: val,
                clearStatusFilter: val == null,
                page: 0,
              );
            },
          );

          if (isWide) {
            return Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 12),
                positionDropdown,
                const SizedBox(width: 12),
                statusDropdown,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchField,
              const SizedBox(height: 10),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  SizedBox(width: 185, child: positionDropdown),
                  SizedBox(width: 175, child: statusDropdown),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCardShell({required Widget child}) {
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: child,
    );
  }

  Widget _buildBannersTableCard(
    BuildContext context,
    BannerFilterState filter,
    PagedResponse<BannerModel> pagedData,
  ) {
    final banners = pagedData.content;

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (banners.isEmpty)
            _buildEmptyState(context)
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final tableWidth = constraints.maxWidth > 860
                    ? constraints.maxWidth
                    : 860.0;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    child: Table(
                      defaultVerticalAlignment:
                          TableCellVerticalAlignment.middle,
                      columnWidths: const {
                        0: FixedColumnWidth(72),
                        1: FlexColumnWidth(3.2),
                        2: FlexColumnWidth(1.35),
                        3: FlexColumnWidth(1.9),
                        4: FlexColumnWidth(1.1),
                        5: FixedColumnWidth(120),
                      },
                      border: const TableBorder(
                        horizontalInside: BorderSide(
                          color: AppColors.borderSubtle,
                          width: 1,
                        ),
                      ),
                      children: [
                        // Header Row
                        TableRow(
                          decoration: BoxDecoration(
                            color: AppColors.warmCream.withValues(alpha: 0.55),
                          ),
                          children: [
                            _headerCell(
                              Text('Order', style: AppTypography.tableHeader),
                            ),
                            _headerCell(
                              Text('Banner', style: AppTypography.tableHeader),
                            ),
                            _headerCell(
                              Text(
                                'Position',
                                style: AppTypography.tableHeader,
                              ),
                            ),
                            _headerCell(
                              Text(
                                'Schedule',
                                style: AppTypography.tableHeader,
                              ),
                            ),
                            _headerCell(
                              Center(
                                child: Text(
                                  'Status',
                                  style: AppTypography.tableHeader,
                                ),
                              ),
                            ),
                            _headerCell(
                              Align(
                                alignment: Alignment.centerRight,
                                child: Text(
                                  'Actions',
                                  style: AppTypography.tableHeader,
                                ),
                              ),
                            ),
                          ],
                        ),

                        // Data Rows
                        for (final banner in banners)
                          _buildBannerRow(context, banner),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (pagedData.totalPages > 1 ||
                pagedData.totalElements > banners.length) ...[
              const Divider(height: 1, color: AppColors.borderSubtle),
              _buildPaginationFooter(filter, pagedData),
            ],
          ],
        ],
      ),
    );
  }

  Widget _headerCell(Widget child) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: child,
    );
  }

  TableRow _buildBannerRow(BuildContext context, BannerModel banner) {
    final subtitle = _buildBannerSubtitle(banner);

    return TableRow(
      decoration: const BoxDecoration(color: AppColors.surfaceCard),
      children: [
        // 1. Display Order
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text(
            '${banner.displayOrder}',
            style: AppTypography.tableCellBold.copyWith(
              color: AppColors.deepCharcoal,
            ),
          ),
        ),

        // 2. Thumbnail + Title + Redirect subtitle
        InkWell(
          onTap: () => context.go('/admin/banners/${banner.id}/edit'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: AppSpacing.roundedMd,
                  child: Container(
                    width: 68,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: AppSpacing.roundedMd,
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child: banner.desktopImageUrl.isNotEmpty
                        ? Image.network(
                            banner.desktopImageUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.broken_image_outlined,
                              size: 20,
                              color: AppColors.textTertiary,
                            ),
                          )
                        : const Icon(
                            Icons.image_outlined,
                            size: 20,
                            color: AppColors.textTertiary,
                          ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        banner.title,
                        style: AppTypography.tableCellBold.copyWith(
                          color: AppColors.deepCharcoal,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: AppTypography.caption.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),

        // 3. Position
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text(
            _formatPosition(banner.displayPosition),
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),

        // 4. Schedule
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Text(
            _formatSchedule(banner),
            style: AppTypography.tableCellSecondary,
          ),
        ),

        // 5. Status
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Center(child: _buildStatusPill(banner.computedStatus)),
        ),

        // 6. Actions (Edit button + quick menu)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              PopupMenuButton<String>(
                icon: const Icon(
                  Icons.more_vert,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 32),
                tooltip: 'More actions',
                onSelected: (val) async {
                  if (val == 'view') {
                    await _showBannerViewDialog(context, banner);
                  } else if (val == 'edit') {
                    context.go('/admin/banners/${banner.id}/edit');
                  } else if (val == 'toggle') {
                    await _toggleBanner(banner);
                  } else if (val == 'delete') {
                    await _deleteBanner(context, banner);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'view',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.visibility_outlined,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'View Banner',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.edit_outlined,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Edit Banner',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Row(
                      children: [
                        Icon(
                          banner.active
                              ? Icons.visibility_off_outlined
                              : Icons.check_circle_outline,
                          size: 16,
                          color: AppColors.textPrimary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          banner.active ? 'Deactivate' : 'Activate',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        const Icon(
                          Icons.delete_outline,
                          size: 16,
                          color: AppColors.error,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Delete Banner',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusPill(String computedStatus) {
    switch (computedStatus) {
      case 'ACTIVE':
        return const _StatusPill(
          label: 'Active',
          bgColor: AppColors.successLight,
          textColor: AppColors.success,
        );
      case 'SCHEDULED':
        return const _StatusPill(
          label: 'Scheduled',
          bgColor: AppColors.warningLight,
          textColor: AppColors.warningDark,
        );
      case 'EXPIRED':
        return const _StatusPill(
          label: 'Expired',
          bgColor: AppColors.errorLight,
          textColor: AppColors.error,
        );
      default:
        return const _StatusPill(
          label: 'Inactive',
          bgColor: AppColors.surfaceVariant,
          textColor: AppColors.textSecondary,
        );
    }
  }

  Widget _buildEmptyState(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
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
                  Icons.campaign_outlined,
                  size: 26,
                  color: AppColors.earthBrown,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'No banners found',
                style: AppTypography.headlineSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'No promotional banners match your active filters yet. Create a campaign banner to showcase on the storefront.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => context.go('/admin/banners/new'),
                    icon: const Icon(Icons.add, size: 17),
                    label: const Text('Create Banner'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.earthBrownDark,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      textStyle: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () {
                      setState(() => _filterResetCounter++);
                      ref.read(bannerFilterProvider.notifier).state =
                          const BannerFilterState();
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.deepCharcoal,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 13,
                      ),
                      textStyle: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.deepCharcoal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                    child: const Text('Reset Filters'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPaginationFooter(
    BannerFilterState filter,
    PagedResponse<BannerModel> pagedData,
  ) {
    final totalElements = pagedData.totalElements;
    final currentPage = pagedData.page;
    final pageSize = pagedData.size > 0 ? pagedData.size : filter.size;
    final totalPages = pagedData.totalPages > 0 ? pagedData.totalPages : 1;

    final startItem = totalElements == 0 ? 0 : (currentPage * pageSize) + 1;
    final endItem = ((currentPage + 1) * pageSize) > totalElements
        ? totalElements
        : ((currentPage + 1) * pageSize);

    final canPrev = currentPage > 0;
    final canNext = currentPage < totalPages - 1;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            'Showing $startItem–$endItem of $totalElements banners',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              OutlinedButton(
                onPressed: canPrev
                    ? () {
                        ref.read(bannerFilterProvider.notifier).state = filter
                            .copyWith(page: currentPage - 1);
                      }
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text('Previous'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: canNext
                    ? () {
                        ref.read(bannerFilterProvider.notifier).state = filter
                            .copyWith(page: currentPage + 1);
                      }
                    : null,
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                ),
                child: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatRedirectTarget(BannerModel banner) {
    final type = banner.redirectType.toUpperCase();
    if (type == 'CATEGORY' &&
        banner.categoryName != null &&
        banner.categoryName!.trim().isNotEmpty) {
      return banner.categoryName!;
    }
    if (type == 'PRODUCT' &&
        banner.productName != null &&
        banner.productName!.trim().isNotEmpty) {
      return banner.productName!;
    }
    if (banner.redirectUrl != null && banner.redirectUrl!.trim().isNotEmpty) {
      return banner.redirectUrl!;
    }
    return '—';
  }

  Future<void> _showBannerViewDialog(BuildContext context, BannerModel banner) {
    final subtitle = _buildBannerSubtitle(banner);
    final hasMobile =
        banner.mobileImageUrl != null &&
        banner.mobileImageUrl!.trim().isNotEmpty;

    return showDialog<void>(
      context: context,
      builder: (dialogCtx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640, maxHeight: 720),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 10,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Text(
                                banner.title,
                                style: AppTypography.headlineSmall.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.deepCharcoal,
                                ),
                              ),
                              _buildStatusPill(banner.computedStatus),
                            ],
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                      icon: const Icon(Icons.close, size: 20),
                      color: AppColors.textSecondary,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 3,
                              child: _BannerPreviewTile(
                                label: 'Desktop Banner',
                                imageUrl: banner.desktopImageUrl,
                              ),
                            ),
                            if (hasMobile) ...[
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                flex: 1,
                                child: _BannerPreviewTile(
                                  label: 'Mobile Banner',
                                  imageUrl: banner.mobileImageUrl!,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: AppSpacing.md),
                        Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: AppColors.warmCream.withValues(alpha: 0.45),
                            borderRadius: AppSpacing.roundedMd,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Wrap(
                            spacing: 24,
                            runSpacing: 12,
                            children: [
                              _DetailMetaChip(
                                label: 'Position',
                                value: _formatPosition(banner.displayPosition),
                              ),
                              _DetailMetaChip(
                                label: 'Display Order',
                                value: '${banner.displayOrder}',
                              ),
                              _DetailMetaChip(
                                label: 'Schedule',
                                value: _formatSchedule(banner),
                              ),
                              _DetailMetaChip(
                                label: 'Redirect Type',
                                value: banner.redirectType,
                              ),
                              _DetailMetaChip(
                                label: 'Redirect Target',
                                value: _formatRedirectTarget(banner),
                              ),
                              if (banner.createdAt != null)
                                _DetailMetaChip(
                                  label: 'Created',
                                  value: _scheduleDateFormat.format(
                                    banner.createdAt!.toLocal(),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        if (banner.description != null &&
                            banner.description!.trim().isNotEmpty) ...[
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Description',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            banner.description!.trim(),
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textPrimary,
                              height: 1.5,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    AppButton(
                      text: 'Close',
                      variant: AppButtonVariant.outline,
                      onPressed: () => Navigator.of(dialogCtx).pop(),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppButton(
                      text: 'Edit Banner',
                      icon: Icons.edit_outlined,
                      variant: AppButtonVariant.primary,
                      onPressed: () {
                        Navigator.of(dialogCtx).pop();
                        if (context.mounted) {
                          context.go('/admin/banners/${banner.id}/edit');
                        }
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _toggleBanner(BannerModel banner) async {
    try {
      await ref
          .read(bannerRepositoryProvider)
          .toggleBannerStatus(banner.id, !banner.active);
      ref.invalidate(bannersListProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to update status: $e')));
      }
    }
  }

  Future<void> _deleteBanner(BuildContext context, BannerModel banner) async {
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Delete Banner',
      message:
          'Are you sure you want to delete banner "${banner.title}"? This action cannot be undone.',
      confirmLabel: 'Delete',
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      try {
        await ref.read(bannerRepositoryProvider).deleteBanner(banner.id);
        ref.invalidate(bannersListProvider);
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text('Delete failed: $e')));
        }
      }
    }
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _StatusPill({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.roundedFull,
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _BannerPreviewTile extends StatelessWidget {
  final String label;
  final String imageUrl;

  const _BannerPreviewTile({required this.label, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: AppSpacing.roundedMd,
          child: Container(
            height: 150,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: imageUrl.trim().isNotEmpty
                ? Image.network(
                    imageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Center(
                      child: Icon(
                        Icons.broken_image_outlined,
                        size: 28,
                        color: AppColors.textTertiary,
                      ),
                    ),
                  )
                : const Center(
                    child: Icon(
                      Icons.image_outlined,
                      size: 28,
                      color: AppColors.textTertiary,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _DetailMetaChip extends StatelessWidget {
  final String label;
  final String value;

  const _DetailMetaChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
