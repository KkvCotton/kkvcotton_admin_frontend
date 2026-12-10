import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/models/traceability_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/providers/traceability_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/views/record_stage_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class LotLifecycleDialog extends ConsumerWidget {
  final int lotId;

  const LotLifecycleDialog({super.key, required this.lotId});

  static Future<void> show(BuildContext context, int lotId) {
    return showDialog<void>(
      context: context,
      builder: (_) => LotLifecycleDialog(lotId: lotId),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lotAsync = ref.watch(cottonLotDetailProvider(lotId));

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 680, maxHeight: 720),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: lotAsync.when(
            loading: () => const SizedBox(
              height: 220,
              child: LoadingIndicator(message: 'Loading lifecycle timeline...'),
            ),
            error: (err, _) => ErrorStateView(
              error: err,
              onRetry: () => ref.invalidate(cottonLotDetailProvider(lotId)),
            ),
            data: (lot) => _buildContent(context, lot),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, CottonLotModel lot) {
    final dateFmt = DateFormat('dd MMM yyyy · hh:mm a');

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Cotton Lot Lifecycle · ${lot.lotCode}',
                    style: AppTypography.titleLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${lot.farmOrigin} • ${lot.cottonVariety} • ${lot.rawWeightKg.toStringAsFixed(0)} kg raw',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Metadata Strip
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.warmCream.withValues(alpha: 0.55),
            borderRadius: AppSpacing.roundedMd,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          child: Wrap(
            spacing: 20,
            runSpacing: 8,
            children: [
              _MetaChip(
                label: 'Linked SKU',
                value: lot.linkedProductSku ?? 'Pending SKU Link',
              ),
              _MetaChip(
                label: 'Certification',
                value: lot.certificationCode?.isNotEmpty == true
                    ? lot.certificationCode!
                    : lot.certificationLabel,
              ),
              if (lot.qrBatchCode != null && lot.qrBatchCode!.isNotEmpty)
                _MetaChip(label: 'QR Batch', value: lot.qrBatchCode!),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 6-stage Progress Strip
        Row(
          children: [
            for (final s in TraceabilityStageOption.all) ...[
              Expanded(
                child: Column(
                  children: [
                    Container(
                      height: 6,
                      decoration: BoxDecoration(
                        color: s.order <= lot.currentStageOrder
                            ? (lot.isFinished
                                  ? AppColors.success
                                  : AppColors.earthBrownDark)
                            : AppColors.borderSubtle,
                        borderRadius: AppSpacing.roundedFull,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${s.order}',
                      style: AppTypography.caption.copyWith(
                        fontWeight: s.order == lot.currentStageOrder
                            ? FontWeight.w700
                            : FontWeight.w500,
                        color: s.order <= lot.currentStageOrder
                            ? AppColors.deepCharcoal
                            : AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              if (s.order < 6) const SizedBox(width: 6),
            ],
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Stage History (${lot.stageLogs.length})',
          style: AppTypography.titleSmall.copyWith(
            fontWeight: FontWeight.w700,
            color: AppColors.deepCharcoal,
          ),
        ),
        const SizedBox(height: 10),

        // Scrollable Timeline
        Flexible(
          child: lot.stageLogs.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'No stage logs recorded yet.',
                      style: AppTypography.bodySmall,
                    ),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  itemCount: lot.stageLogs.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 16, color: AppColors.borderSubtle),
                  itemBuilder: (_, idx) {
                    final log = lot.stageLogs[idx];
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 26,
                          height: 26,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: log.stageOrder == 6
                                ? AppColors.successLight
                                : AppColors.warmCream,
                            shape: BoxShape.circle,
                          ),
                          child: Text(
                            '${log.stageOrder}',
                            style: AppTypography.labelSmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: log.stageOrder == 6
                                  ? AppColors.success
                                  : AppColors.earthBrown,
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Expanded(
                                    child: Text(
                                      log.stageLabel,
                                      style: AppTypography.labelLarge.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.deepCharcoal,
                                      ),
                                    ),
                                  ),
                                  if (log.recordedAt != null)
                                    Text(
                                      dateFmt.format(log.recordedAt!.toLocal()),
                                      style: AppTypography.caption.copyWith(
                                        color: AppColors.textTertiary,
                                      ),
                                    ),
                                ],
                              ),
                              if (log.facilityName != null ||
                                  log.location != null) ...[
                                const SizedBox(height: 3),
                                Text(
                                  [
                                    if (log.facilityName != null)
                                      log.facilityName!,
                                    if (log.location != null) log.location!,
                                    if (log.outputWeightKg != null)
                                      '${log.outputWeightKg!.toStringAsFixed(0)} kg output',
                                  ].join(' • '),
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                              ],
                              if (log.notes != null &&
                                  log.notes!.isNotEmpty) ...[
                                const SizedBox(height: 3),
                                Text(
                                  log.notes!,
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.textTertiary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
        ),
        const SizedBox(height: 18),

        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            if (!lot.isFinished) ...[
              const SizedBox(width: 10),
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await RecordStageDialog.show(context, lot);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.earthBrownDark,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Record Stage'),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _MetaChip extends StatelessWidget {
  final String label;
  final String value;

  const _MetaChip({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.caption.copyWith(color: AppColors.textTertiary),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: AppTypography.labelMedium.copyWith(
            fontWeight: FontWeight.w600,
            color: AppColors.deepCharcoal,
          ),
        ),
      ],
    );
  }
}
