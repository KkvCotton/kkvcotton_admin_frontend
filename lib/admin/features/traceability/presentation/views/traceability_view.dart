import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/models/traceability_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/providers/traceability_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class TraceabilityView extends ConsumerStatefulWidget {
  const TraceabilityView({super.key});

  @override
  ConsumerState<TraceabilityView> createState() => _TraceabilityViewState();
}

class _TraceabilityViewState extends ConsumerState<TraceabilityView> {
  int? _filterResetCounter;

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final overviewAsync = ref.watch(traceabilityOverviewProvider);
    final lotsAsync = ref.watch(cottonLotsListProvider);
    final filter = ref.watch(traceabilityFilterProvider);

    return AdminLayout(
      title: 'Traceability Management',
      breadcrumbs: const ['KKV Cotton', 'Traceability'],
      primaryAction: ElevatedButton.icon(
        onPressed: () => context.go('/admin/traceability/new'),
        icon: const Icon(Icons.add, size: 17),
        label: const Text('Register Raw Lot'),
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
          _buildKpiRow(overviewAsync),
          const SizedBox(height: AppSpacing.md),
          _buildFilterBar(filter),
          const SizedBox(height: AppSpacing.md),
          lotsAsync.when(
            loading: () => _buildCardShell(
              child: const Padding(
                padding: EdgeInsets.all(AppSpacing.xxl),
                child: LoadingIndicator(
                  message: 'Loading cotton lifecycle batches from backend...',
                ),
              ),
            ),
            error: (err, _) => ErrorStateView(
              error: err,
              onRetry: () {
                ref.invalidate(traceabilityOverviewProvider);
                ref.invalidate(cottonLotsListProvider);
              },
            ),
            data: (pagedData) =>
                _buildBatchesTableCard(context, filter, pagedData),
          ),
        ],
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

  Widget _buildKpiRow(AsyncValue<TraceabilityOverviewModel> overviewAsync) {
    final overview =
        overviewAsync.valueOrNull ??
        const TraceabilityOverviewModel(
          activeCottonLots: 0,
          distinctFarms: 0,
          farmLocationsSummary: '',
          gotsCertifiedPercent: 0,
          gotsCertifiedCount: 0,
          inProcessingCount: 0,
          finishedQrBatchesCount: 0,
        );

    final activeSubtitle = overview.distinctFarms > 0
        ? '${overview.distinctFarms} ${overview.distinctFarms == 1 ? 'farm' : 'farms'}${overview.farmLocationsSummary.isNotEmpty ? ' · ${overview.farmLocationsSummary}' : ''}'
        : 'No active farms registered';

    final gotsPctText = overview.gotsCertifiedPercent == 0
        ? '0%'
        : '${overview.gotsCertifiedPercent.toStringAsFixed(1)}%';

    final cards = [
      _TraceKpiCard(
        title: 'Active Cotton Lots',
        value: '${overview.activeCottonLots}',
        subtitle: activeSubtitle,
        subtitleColor: overview.distinctFarms > 0
            ? AppColors.success
            : AppColors.textSecondary,
      ),
      _TraceKpiCard(
        title: 'GOTS Certified',
        value: gotsPctText,
        subtitle: 'Verified lot certificates',
        subtitleColor: AppColors.textSecondary,
      ),
      _TraceKpiCard(
        title: 'In Processing',
        value: '${overview.inProcessingCount}',
        subtitle: 'Ginning, spinning & dyeing',
        subtitleColor: AppColors.warningDark,
      ),
      _TraceKpiCard(
        title: 'Finished QR Batches',
        value: '${overview.finishedQrBatchesCount}',
        subtitle: 'Linked to live catalog SKUs',
        subtitleColor: AppColors.textSecondary,
      ),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 900 ? 4 : (width >= 560 ? 2 : 1);
        const spacing = AppSpacing.md;
        final itemWidth = (width - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: [
            for (final card in cards) SizedBox(width: itemWidth, child: card),
          ],
        );
      },
    );
  }

  Widget _buildFilterBar(TraceabilityFilterState filter) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 820;

          final searchField = AppSearchField(
            key: ValueKey('traceability-search-${_filterResetCounter ?? 0}'),
            hint: 'Search Lot ID, Farm Origin, or SKU...',
            initialValue: filter.search,
            onSearch: (val) {
              ref.read(traceabilityFilterProvider.notifier).state = filter
                  .copyWith(search: val, page: 0);
            },
          );

          final stageDropdown = AppDropdown<String?>(
            value: filter.stage,
            hint: 'All Stages (Raw → Product)',
            width: isWide ? 220 : null,
            isExpanded: true,
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text(
                  'All Stages (Raw → Product)',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              for (final stage in TraceabilityStageOption.all)
                DropdownMenuItem<String?>(
                  value: stage.value,
                  child: Text(stage.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (val) {
              ref.read(traceabilityFilterProvider.notifier).state = val == null
                  ? filter.copyWith(clearStage: true, page: 0)
                  : filter.copyWith(stage: val, page: 0);
            },
          );

          final certDropdown = AppDropdown<String?>(
            value: filter.certificationType,
            hint: 'All Certifications',
            width: isWide ? 185 : null,
            isExpanded: true,
            items: [
              const DropdownMenuItem<String?>(
                value: null,
                child: Text(
                  'All Certifications',
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              for (final cert in CertificationOption.all)
                DropdownMenuItem<String?>(
                  value: cert.value,
                  child: Text(cert.label, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (val) {
              ref.read(traceabilityFilterProvider.notifier).state = val == null
                  ? filter.copyWith(clearCertification: true, page: 0)
                  : filter.copyWith(certificationType: val, page: 0);
            },
          );

          if (isWide) {
            return Row(
              children: [
                Expanded(child: searchField),
                const SizedBox(width: 12),
                stageDropdown,
                const SizedBox(width: 12),
                certDropdown,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              searchField,
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(child: stageDropdown),
                  const SizedBox(width: 10),
                  Expanded(child: certDropdown),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBatchesTableCard(
    BuildContext context,
    TraceabilityFilterState filter,
    PagedResponse<CottonLotModel> pagedData,
  ) {
    final lots = pagedData.content;

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  'Raw-to-Product Lifecycle Batches',
                  style: AppTypography.titleLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepCharcoal,
                  ),
                ),
                Text(
                  'Showing ${lots.length} of ${pagedData.totalElements} ${pagedData.totalElements == 1 ? 'lot' : 'lots'}',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          if (lots.isEmpty)
            _buildEmptyState(context, filter)
          else ...[
            LayoutBuilder(
              builder: (context, constraints) {
                final tableWidth = constraints.maxWidth > 920
                    ? constraints.maxWidth
                    : 920.0;

                return SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: SizedBox(
                    width: tableWidth,
                    child: Table(
                      defaultVerticalAlignment:
                          TableCellVerticalAlignment.middle,
                      columnWidths: const {
                        0: FlexColumnWidth(1.5),
                        1: FlexColumnWidth(2.4),
                        2: FlexColumnWidth(1.8),
                        3: FlexColumnWidth(1.4),
                        4: FlexColumnWidth(1.4),
                        5: FixedColumnWidth(156),
                      },
                      border: const TableBorder(
                        top: BorderSide(color: AppColors.borderSubtle),
                        horizontalInside: BorderSide(
                          color: AppColors.borderSubtle,
                        ),
                      ),
                      children: [
                        TableRow(
                          decoration: BoxDecoration(
                            color: AppColors.warmCream.withValues(alpha: 0.65),
                          ),
                          children: const [
                            _TableHeaderCell(label: 'Lot ID'),
                            _TableHeaderCell(label: 'Farm Origin & Variety'),
                            _TableHeaderCell(label: 'Current Stage'),
                            _TableHeaderCell(label: 'Linked SKU'),
                            _TableHeaderCell(label: 'Certification'),
                            _TableHeaderCell(
                              label: 'Actions',
                              alignment: Alignment.centerRight,
                            ),
                          ],
                        ),
                        for (final lot in lots) _buildLotRow(context, lot),
                      ],
                    ),
                  ),
                );
              },
            ),
            if (pagedData.totalPages > 1)
              _buildPaginationFooter(filter, pagedData),
          ],
        ],
      ),
    );
  }

  TableRow _buildLotRow(BuildContext context, CottonLotModel lot) {
    final bool usePrimaryRecordButton =
        lot.currentStageOrder >= 2 && lot.currentStageOrder <= 5;

    return TableRow(
      children: [
        // 1. Lot ID
        InkWell(
          onTap: () => context.go('/admin/traceability/${lot.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Text(
              lot.lotCode,
              style: AppTypography.tableCellBold.copyWith(
                color: AppColors.deepCharcoal,
              ),
            ),
          ),
        ),

        // 2. Farm Origin & Variety
        InkWell(
          onTap: () => context.go('/admin/traceability/${lot.id}'),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  lot.farmOrigin,
                  style: AppTypography.tableCellBold.copyWith(
                    color: AppColors.deepCharcoal,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
                Text(
                  '${lot.cottonVariety} · ${lot.rawWeightKg.toStringAsFixed(0)} kg raw',
                  style: AppTypography.tableCellSecondary,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ),

        // 3. Current Stage Pill
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Align(
            alignment: Alignment.centerLeft,
            child: _buildStagePill(lot),
          ),
        ),

        // 4. Linked SKU
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child:
              lot.linkedProductSku != null && lot.linkedProductSku!.isNotEmpty
              ? Text(
                  lot.linkedProductSku!,
                  style: AppTypography.tableCellBold.copyWith(
                    color: AppColors.deepCharcoal,
                  ),
                )
              : Text(
                  'Pending SKU Link',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
        ),

        // 5. Certification
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: _buildCertificationText(lot),
        ),

        // 6. Actions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Align(
            alignment: Alignment.centerRight,
            child: usePrimaryRecordButton
                ? ElevatedButton(
                    onPressed: () => context.go(
                      '/admin/traceability/${lot.id}/record-stage',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.earthBrownDark,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                    child: const Text('Record Stage'),
                  )
                : OutlinedButton(
                    onPressed: () =>
                        context.go('/admin/traceability/${lot.id}'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.deepCharcoal,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 14,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: AppTypography.labelSmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.deepCharcoal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                    child: const Text('View Lifecycle'),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildStagePill(CottonLotModel lot) {
    final Color bgColor;
    final Color textColor;

    if (lot.currentStageOrder == 6) {
      bgColor = AppColors.successLight;
      textColor = AppColors.success;
    } else if (lot.currentStageOrder >= 2) {
      bgColor = AppColors.warningLight;
      textColor = AppColors.warningDark;
    } else {
      bgColor = AppColors.warmCream;
      textColor = AppColors.textSecondary;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.roundedFull,
      ),
      child: Text(
        lot.currentStageLabel,
        style: AppTypography.labelMedium.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildCertificationText(CottonLotModel lot) {
    final isPending = lot.certificationType == 'AUDIT_PENDING';
    final displayText =
        !isPending &&
            lot.certificationCode != null &&
            lot.certificationCode!.isNotEmpty
        ? lot.certificationCode!
        : lot.certificationLabel;

    return Text(
      displayText,
      style: AppTypography.labelMedium.copyWith(
        fontWeight: FontWeight.w600,
        color: isPending ? AppColors.warningDark : AppColors.info,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
  }

  Widget _buildEmptyState(
    BuildContext context,
    TraceabilityFilterState filter,
  ) {
    final hasFilters =
        filter.search.isNotEmpty ||
        filter.stage != null ||
        filter.certificationType != null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      child: Center(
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
                Icons.verified_outlined,
                color: AppColors.earthBrown,
                size: 26,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasFilters
                  ? 'No matching cotton lots found'
                  : 'No cotton lots registered yet',
              style: AppTypography.headlineSmall.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.deepCharcoal,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              hasFilters
                  ? 'Try adjusting your search query, stage filter, or certification filter.'
                  : 'Register your first raw cotton harvest lot to track farm-to-product lifecycle and certifications.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            if (hasFilters)
              OutlinedButton(
                onPressed: () {
                  setState(
                    () => _filterResetCounter = (_filterResetCounter ?? 0) + 1,
                  );
                  ref.read(traceabilityFilterProvider.notifier).state =
                      const TraceabilityFilterState();
                },
                child: const Text('Reset Filters'),
              )
            else
              ElevatedButton.icon(
                onPressed: () => context.go('/admin/traceability/new'),
                icon: const Icon(Icons.add, size: 17),
                label: const Text('Register First Raw Lot'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.earthBrownDark,
                  foregroundColor: Colors.white,
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaginationFooter(
    TraceabilityFilterState filter,
    PagedResponse<CottonLotModel> pagedData,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: AppColors.borderSubtle)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Page ${pagedData.page + 1} of ${pagedData.totalPages} · ${pagedData.totalElements} total lots',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Row(
            children: [
              OutlinedButton(
                onPressed: pagedData.first
                    ? null
                    : () {
                        ref.read(traceabilityFilterProvider.notifier).state =
                            filter.copyWith(page: pagedData.page - 1);
                      },
                child: const Text('Previous'),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: pagedData.last
                    ? null
                    : () {
                        ref.read(traceabilityFilterProvider.notifier).state =
                            filter.copyWith(page: pagedData.page + 1);
                      },
                child: const Text('Next'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TraceKpiCard extends StatelessWidget {
  final String title;
  final String value;
  final String subtitle;
  final Color subtitleColor;

  const _TraceKpiCard({
    required this.title,
    required this.value,
    required this.subtitle,
    required this.subtitleColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: AppTypography.displayMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: AppTypography.labelMedium.copyWith(
              color: subtitleColor,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _TableHeaderCell extends StatelessWidget {
  final String label;
  final Alignment alignment;

  const _TableHeaderCell({
    required this.label,
    this.alignment = Alignment.centerLeft,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Align(
        alignment: alignment,
        child: Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
