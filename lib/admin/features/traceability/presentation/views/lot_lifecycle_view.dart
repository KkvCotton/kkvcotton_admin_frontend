import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/models/traceability_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/providers/traceability_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class LotLifecycleView extends ConsumerWidget {
  final int lotId;

  const LotLifecycleView({super.key, required this.lotId});

  static final DateFormat _dateFmt = DateFormat('dd MMM yyyy');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final lotAsync = ref.watch(cottonLotDetailProvider(lotId));

    return lotAsync.when(
      loading: () => AdminLayout(
        title: 'Cotton Lot Lifecycle',
        backLabel: 'Back to Traceability',
        onBack: () => context.go('/admin/traceability'),
        adminName: authState.admin?.fullName ?? 'Administrator',
        adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
        isSuperAdmin: authState.isSuperAdmin,
        onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
        child: const LoadingIndicator(message: 'Loading lifecycle timeline...'),
      ),
      error: (err, _) => AdminLayout(
        title: 'Cotton Lot Lifecycle',
        backLabel: 'Back to Traceability',
        onBack: () => context.go('/admin/traceability'),
        adminName: authState.admin?.fullName ?? 'Administrator',
        adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
        isSuperAdmin: authState.isSuperAdmin,
        onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
        child: ErrorStateView(
          error: err,
          onRetry: () => ref.invalidate(cottonLotDetailProvider(lotId)),
        ),
      ),
      data: (lot) {
        final isComplete = lot.currentStageOrder >= 6;
        final skuText = lot.linkedProductSku != null
            ? 'finished SKU ${lot.linkedProductSku}'
            : 'pending catalog SKU';

        return AdminLayout(
          title: 'Lot #${lot.lotCode} Lifecycle',
          subtitle:
              'End-to-end chain of custody from ${lot.farmOrigin} to $skuText.',
          breadcrumbs: ['Traceability', lot.lotCode],
          backLabel: 'Back to Traceability',
          onBack: () => context.go('/admin/traceability'),
          topRightAction: isComplete
              ? null
              : ElevatedButton.icon(
                  onPressed: () =>
                      context.go('/admin/traceability/${lot.id}/record-stage'),
                  icon: const Icon(Icons.task_alt_rounded, size: 16),
                  label: const Text('Record Next Stage'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.earthBrownDark,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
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
          primaryAction: _buildVerifiedBadge(lot),
          adminName: authState.admin?.fullName ?? 'Administrator',
          adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
          isSuperAdmin: authState.isSuperAdmin,
          onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isTwoCol = constraints.maxWidth >= 880;
              final timelineCard = _buildTimelineCard(context, lot);
              final rightCol = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildLinkedSkuCard(context, lot),
                  const SizedBox(height: AppSpacing.md),
                  _buildQrPassportCard(lot),
                ],
              );

              if (isTwoCol) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: timelineCard),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(flex: 1, child: rightCol),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  timelineCard,
                  const SizedBox(height: AppSpacing.md),
                  rightCol,
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildVerifiedBadge(CottonLotModel lot) {
    final isComplete = lot.currentStageOrder >= 6;
    final certPart =
        lot.certificationCode != null && lot.certificationCode!.isNotEmpty
        ? ' · ${lot.certificationCode}'
        : '';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: isComplete ? AppColors.successLight : AppColors.warningLight,
        borderRadius: AppSpacing.roundedFull,
      ),
      child: Text(
        '${lot.currentStageOrder} / 6 Stages Verified$certPart',
        style: AppTypography.labelSmall.copyWith(
          color: isComplete ? AppColors.success : AppColors.warningDark,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTimelineCard(BuildContext context, CottonLotModel lot) {
    final logsByStage = <String, TraceabilityStageLogModel>{};
    for (final log in lot.stageLogs) {
      logsByStage[log.stage] = log;
    }

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Raw Cotton → Finished Product Timeline',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.only(left: 18),
            decoration: const BoxDecoration(
              border: Border(
                left: BorderSide(color: AppColors.border, width: 1.5),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (int i = 0; i < TraceabilityStageOption.all.length; i++) ...[
                  _buildTimelineItem(
                    context: context,
                    stage: TraceabilityStageOption.all[i],
                    lot: lot,
                    log: logsByStage[TraceabilityStageOption.all[i].value],
                  ),
                  if (i < TraceabilityStageOption.all.length - 1)
                    const SizedBox(height: 20),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimelineItem({
    required BuildContext context,
    required TraceabilityStageOption stage,
    required CottonLotModel lot,
    required TraceabilityStageLogModel? log,
  }) {
    final isCompleted = log != null || stage.order <= lot.currentStageOrder;
    final DateTime? dateValue = log?.completionDate ?? log?.recordedAt?.toLocal();
    final dateText = dateValue != null ? _dateFmt.format(dateValue) : null;

    final details = <String>[];
    if (log != null) {
      if (log.facilityName != null && log.facilityName!.isNotEmpty) {
        details.add(log.facilityName!);
      }
      if (log.outputWeightKg != null && stage.order == 1) {
        details.add(
          '${lot.cottonVariety} · ${log.outputWeightKg!.toStringAsFixed(0)} kg raw seed cotton',
        );
      } else {
        if (log.inputQuantity != null) {
          details.add('${_trimNum(log.inputQuantity!)} input');
        }
        if (log.outputYield != null) {
          details.add('${_trimNum(log.outputYield!)} output yield');
        }
      }
      if (stage.order == 1 && lot.moisturePercent != null) {
        details.add('Moisture ${_trimNum(lot.moisturePercent!)}%');
      }
      if (log.notes != null && log.notes!.isNotEmpty) {
        details.add(log.notes!);
      }
    } else if (stage.order == 1) {
      details.add(
        '${lot.farmOrigin} · ${lot.cottonVariety} · ${lot.rawWeightKg.toStringAsFixed(0)} kg raw',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                stage.label,
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: isCompleted
                      ? AppColors.deepCharcoal
                      : AppColors.textTertiary,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(
                color: isCompleted
                    ? AppColors.successLight
                    : AppColors.surfaceVariant,
                borderRadius: AppSpacing.roundedFull,
              ),
              child: Text(
                isCompleted
                    ? (dateText != null ? 'Completed · $dateText' : 'Completed')
                    : 'Pending',
                style: AppTypography.labelSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: isCompleted
                      ? AppColors.success
                      : AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          details.isNotEmpty
              ? details.join(' · ')
              : 'Awaiting stage transition verification',
          style: AppTypography.bodySmall.copyWith(
            color: isCompleted
                ? AppColors.textSecondary
                : AppColors.textTertiary,
            height: 1.4,
          ),
        ),
        if (log != null && log.media.isNotEmpty) ...[
          const SizedBox(height: 8),
          _buildStageMediaChips(context, stage, log.media),
        ],
      ],
    );
  }

  Widget _buildStageMediaChips(
    BuildContext context,
    TraceabilityStageOption stage,
    List<TraceabilityMediaItemModel> media,
  ) {
    final photos = media.where((m) => m.isImage).toList();
    final videos = media.where((m) => m.isVideo).toList();

    final photoLabel = stage.order == 1
        ? '${photos.length} ${photos.length == 1 ? 'Field Photo' : 'Field Photos'}'
        : '${photos.length} ${photos.length == 1 ? 'Stage Photo' : 'Stage Photos'}';

    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        if (photos.isNotEmpty)
          _EvidenceChip(
            icon: Icons.photo_library_outlined,
            label: photoLabel,
            onTap: () => _showPhotoGalleryDialog(context, stage.label, photos),
          ),
        for (final video in videos)
          _EvidenceChip(
            icon: Icons.smart_display_outlined,
            label: stage.order == 1 ? 'Harvest Video' : 'Process Video',
            onTap: () => _showVideoInfoDialog(context, stage.label, video),
          ),
      ],
    );
  }

  void _showPhotoGalleryDialog(
    BuildContext context,
    String stageLabel,
    List<TraceabilityMediaItemModel> photos,
  ) {
    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680, maxHeight: 620),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '$stageLabel · Photos (${photos.length})',
                        style: AppTypography.titleLarge.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepCharcoal,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Flexible(
                  child: GridView.builder(
                    shrinkWrap: true,
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 1.0,
                        ),
                    itemCount: photos.length,
                    itemBuilder: (_, idx) {
                      final p = photos[idx];
                      final url = AppConfig.resolveMediaUrl(p.fileUrl);
                      return ClipRRect(
                        borderRadius: AppSpacing.roundedMd,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              url,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Container(
                                color: AppColors.warmCream,
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.broken_image_outlined,
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ),
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                color: Colors.black.withValues(alpha: 0.55),
                                child: Text(
                                  p.fileName,
                                  style: AppTypography.caption.copyWith(
                                    color: Colors.white,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showVideoInfoDialog(
    BuildContext context,
    String stageLabel,
    TraceabilityMediaItemModel video,
  ) {
    final fullUrl = AppConfig.resolveMediaUrl(video.fileUrl);
    final sizeMb = video.fileSizeBytes != null
        ? '${(video.fileSizeBytes! / (1024 * 1024)).toStringAsFixed(1)} MB'
        : null;

    showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedXl),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: AppColors.warmCream,
                        borderRadius: AppSpacing.roundedMd,
                      ),
                      child: const Icon(
                        Icons.smart_display_outlined,
                        color: AppColors.earthBrown,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            video.fileName,
                            style: AppTypography.titleSmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.deepCharcoal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            [
                              stageLabel,
                              ?sizeMb,
                            ].join(' · '),
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      icon: const Icon(Icons.close, size: 20),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream.withValues(alpha: 0.55),
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: SelectableText(
                    fullUrl,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () async {
                        await Clipboard.setData(ClipboardData(text: fullUrl));
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(
                            const SnackBar(
                              content: Text('Video URL copied to clipboard.'),
                              backgroundColor: AppColors.deepCharcoal,
                            ),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy, size: 15),
                      label: const Text('Copy Video URL'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.earthBrownDark,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('Close'),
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

  Widget _buildLinkedSkuCard(BuildContext context, CottonLotModel lot) {
    final hasProduct = lot.linkedProductId != null;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Linked Storefront SKU',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            onTap: hasProduct
                ? () => context.go('/admin/products/${lot.linkedProductId}/edit')
                : null,
            borderRadius: AppSpacing.roundedMd,
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: AppSpacing.roundedMd,
                  child: Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: AppSpacing.roundedMd,
                      border: Border.all(color: AppColors.borderSubtle),
                    ),
                    child:
                        lot.linkedProductImageUrl != null &&
                            lot.linkedProductImageUrl!.isNotEmpty
                        ? Image.network(
                            AppConfig.resolveMediaUrl(
                              lot.linkedProductImageUrl!,
                            ),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(
                              Icons.inventory_2_outlined,
                              size: 22,
                              color: AppColors.textTertiary,
                            ),
                          )
                        : const Icon(
                            Icons.inventory_2_outlined,
                            size: 22,
                            color: AppColors.earthBrown,
                          ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lot.linkedProductName ?? 'Pending Storefront Link',
                        style: AppTypography.titleSmall.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.deepCharcoal,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        lot.linkedProductSku != null
                            ? 'SKU: ${lot.linkedProductSku}'
                            : 'Link an SKU via Record Next Stage',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.warmCream.withValues(alpha: 0.75),
              borderRadius: AppSpacing.roundedMd,
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Units Produced',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  lot.unitsProduced != null
                      ? '${lot.unitsProduced} units'
                      : 'Pending QA',
                  style: AppTypography.titleSmall.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQrPassportCard(CottonLotModel lot) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppSpacing.roundedLg,
            ),
            child: const Icon(
              Icons.qr_code_2_rounded,
              size: 36,
              color: AppColors.earthBrown,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Customer QR Passport',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Scanning the woven care label opens this verified farm-to-home journey on the storefront.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
            textAlign: TextAlign.center,
          ),
          if (lot.qrBatchCode != null && lot.qrBatchCode!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.warmCream.withValues(alpha: 0.75),
                borderRadius: AppSpacing.roundedFull,
              ),
              child: Text(
                lot.qrBatchCode!,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.earthBrown,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  String _trimNum(double value) {
    if ((value - value.roundToDouble()).abs() < 0.001) {
      return value.round().toString();
    }
    return value.toString();
  }
}

class _EvidenceChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _EvidenceChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedSm,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.warmCream.withValues(alpha: 0.75),
          borderRadius: AppSpacing.roundedSm,
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppColors.earthBrown),
            const SizedBox(width: 6),
            Text(
              label,
              style: AppTypography.caption.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
