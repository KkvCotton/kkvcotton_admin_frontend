import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/home/data/customer_catalog_repository.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_empty_state_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class TraceabilityView extends ConsumerStatefulWidget {
  final String? initialQuery;

  const TraceabilityView({super.key, this.initialQuery});

  @override
  ConsumerState<TraceabilityView> createState() => _TraceabilityViewState();
}

class _TraceabilityViewState extends ConsumerState<TraceabilityView> {
  final TextEditingController _lookupController = TextEditingController();
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');

  bool _isLoading = true;
  String? _errorMessage;
  String? _searchedQuery;
  String? _fallbackVerifiedLotCode;
  CustomerCottonLotPassport? _passport;

  @override
  void initState() {
    super.initState();
    if (widget.initialQuery != null && widget.initialQuery!.trim().isNotEmpty) {
      _lookupController.text = widget.initialQuery!.trim();
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadPassport(query: widget.initialQuery);
    });
  }

  @override
  void didUpdateWidget(covariant TraceabilityView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialQuery != oldWidget.initialQuery) {
      _lookupController.text = widget.initialQuery?.trim() ?? '';
      _loadPassport(query: widget.initialQuery);
    }
  }

  @override
  void dispose() {
    _lookupController.dispose();
    super.dispose();
  }

  Future<void> _loadPassport({String? query}) async {
    final trimmedQuery = query?.trim();
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _searchedQuery =
          (trimmedQuery != null && trimmedQuery.isNotEmpty) ? trimmedQuery : null;
    });

    try {
      final repo = ref.read(customerCatalogRepositoryProvider);
      final result = await repo.getTraceabilityPassport(query: trimmedQuery);

      if (result == null &&
          trimmedQuery != null &&
          trimmedQuery.isNotEmpty &&
          _fallbackVerifiedLotCode == null) {
        try {
          final fallback = await repo.getTraceabilityPassport();
          if (fallback != null && fallback.lotCode.trim().isNotEmpty) {
            _fallbackVerifiedLotCode = fallback.lotCode.trim();
          }
        } catch (_) {}
      }

      if (!mounted) return;
      setState(() {
        _passport = result;
        if (result != null && result.lotCode.trim().isNotEmpty) {
          _fallbackVerifiedLotCode ??= result.lotCode.trim();
        }
        if (result != null &&
            _lookupController.text.trim().isEmpty &&
            result.lotCode.isNotEmpty) {
          _lookupController.text = result.lotCode;
        }
        if (result == null) {
          _errorMessage = (trimmedQuery != null && trimmedQuery.isNotEmpty)
              ? 'No verified cotton lot found matching "$trimmedQuery".'
              : 'No active cotton traceability batches available yet.';
        }
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _passport = null;
        _isLoading = false;
        _errorMessage =
            'Unable to verify cotton passport right now. Please try a different Lot ID or SKU.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    final isEmptyState = !_isLoading && (_errorMessage != null || _passport == null);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: isEmptyState && !isMobile ? AppSpacing.xxxl : AppSpacing.xl,
        ),
        child: isEmptyState
            ? Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 840),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildPassportBannerCard(isMobile),
                      const SizedBox(height: AppSpacing.lg),
                      _buildErrorOrEmptyCard(),
                      const SizedBox(height: AppSpacing.xl),
                    ],
                  ),
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildPassportBannerCard(isMobile),
                  const SizedBox(height: AppSpacing.lg),
                  if (_isLoading)
                    const SizedBox(
                      height: 280,
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.earthBrown,
                        ),
                      ),
                    )
                  else if (_passport != null) ...[
                    _buildMetricRow(_passport!, isMobile),
                    const SizedBox(height: AppSpacing.xl),
                    _buildTimelineSection(_passport!, isMobile),
                  ],
                  const SizedBox(height: AppSpacing.xl),
                ],
              ),
      ),
    );
  }

  Widget _buildPassportBannerCard(bool isMobile) {
    final lot = _passport;
    final sampleLot = _fallbackVerifiedLotCode ?? 'LOT-204';
    final headlineText = lot != null ? 'Verified Origin: Lot #${lot.lotCode}' : null;

    final String? subtitleText;
    if (lot != null &&
        lot.linkedProductName != null &&
        lot.linkedProductName!.trim().isNotEmpty) {
      final skuSuffix = (lot.linkedProductSku != null &&
              lot.linkedProductSku!.trim().isNotEmpty)
          ? ' (SKU: ${lot.linkedProductSku})'
          : '';
      subtitleText =
          'Inspect the complete farm-to-loom chain of custody for ${lot.linkedProductName}$skuSuffix.';
    } else if (lot != null) {
      subtitleText =
          'Inspect the complete farm-to-loom chain of custody from ${lot.farmOrigin} (${lot.cottonVariety}).';
    } else {
      subtitleText = null;
    }

    final Widget searchPromptSubtitle = subtitleText != null
        ? Text(
            subtitleText,
            style: (isMobile ? AppTypography.bodySmall : AppTypography.bodyMedium)
                .copyWith(color: AppColors.textSecondary),
          )
        : RichText(
            text: TextSpan(
              style: (isMobile ? AppTypography.bodySmall : AppTypography.bodyMedium)
                  .copyWith(color: AppColors.textSecondary),
              children: [
                const TextSpan(text: 'Search by Lot ID (e.g. '),
                TextSpan(
                  text: sampleLot,
                  style: (isMobile
                          ? AppTypography.bodySmall
                          : AppTypography.bodyMedium)
                      .copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const TextSpan(text: ') or scan your garment tag.'),
              ],
            ),
          );

    final lookupControls = Row(
      children: [
        Expanded(
          child: TextField(
            controller: _lookupController,
            onSubmitted: (_) => _loadPassport(query: _lookupController.text),
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textPrimary,
            ),
            decoration: AppInputDecorations.form(
              hint: 'Enter Lot Code or SKU...',
              prefixIcon: const Icon(
                Icons.qr_code_2,
                size: 18,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.sm),
        SizedBox(
          height: 44,
          child: ElevatedButton(
            onPressed: _isLoading
                ? null
                : () => _loadPassport(query: _lookupController.text),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.earthBrownDark,
              foregroundColor: AppColors.cottonWhite,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              shape: const RoundedRectangleBorder(
                borderRadius: AppSpacing.roundedMd,
              ),
            ),
            child: Text(
              lot != null ? 'Verify Batch' : 'Verify',
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.cottonWhite,
              ),
            ),
          ),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? AppSpacing.lg : AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.warmCream.withValues(alpha: 0.7),
        borderRadius: AppSpacing.roundedXl,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'PUBLIC QR COTTON PASSPORT',
                  style: AppTypography.labelSmall.copyWith(
                    color: AppColors.earthBrown,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                  ),
                ),
                if (headlineText != null) ...[
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    headlineText,
                    style: AppTypography.headlineLarge.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 6),
                searchPromptSubtitle,
                const SizedBox(height: AppSpacing.md),
                lookupControls,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  flex: 56,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'PUBLIC QR COTTON PASSPORT',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.earthBrown,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.1,
                        ),
                      ),
                      if (headlineText != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          headlineText,
                          style: AppTypography.displaySmall.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 6),
                      searchPromptSubtitle,
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.xl),
                Expanded(
                  flex: 44,
                  child: lookupControls,
                ),
              ],
            ),
    );
  }

  Widget _buildMetricRow(CustomerCottonLotPassport lot, bool isMobile) {
    final harvestDateLabel = lot.harvestDate != null
        ? _dateFormat.format(lot.harvestDate!)
        : 'Recorded Harvest';
    final harvestSub = lot.rawWeightKg != null
        ? '${lot.cottonVariety} · ${lot.rawWeightKg!.toStringAsFixed(0)} kg raw'
        : lot.cottonVariety;

    final certTitle = (lot.certificationLabel != null &&
            lot.certificationLabel!.trim().isNotEmpty)
        ? lot.certificationLabel!
        : 'Certification';
    final certValue = (lot.certificationCode != null &&
            lot.certificationCode!.trim().isNotEmpty)
        ? lot.certificationCode!
        : 'Verified Batch';
    final certSub = lot.stapleLengthMm != null
        ? '${lot.stapleLengthMm} mm staple${lot.moisturePercent != null ? ' · ${lot.moisturePercent}% moisture' : ''}'
        : 'Zero Optical Brighteners';

    final stageSub = lot.unitsProduced != null
        ? '${lot.unitsProduced} units produced'
        : (lot.qrBatchCode ?? 'Traceable Chain');

    final cards = [
      _MetricSummaryCard(
        label: 'Harvest Cooperative',
        value: lot.farmOrigin,
        sub: (lot.farmLocation != null && lot.farmLocation!.isNotEmpty)
            ? '${lot.farmLocation} · ${lot.cottonVariety}'
            : lot.cottonVariety,
      ),
      _MetricSummaryCard(
        label: 'Harvest Date',
        value: harvestDateLabel,
        sub: harvestSub,
      ),
      _MetricSummaryCard(
        label: certTitle,
        value: certValue,
        sub: certSub,
      ),
      _MetricSummaryCard(
        label: 'Current Stage',
        value: lot.currentStageLabel.isNotEmpty
            ? lot.currentStageLabel
            : 'In Processing',
        sub: stageSub,
      ),
    ];

    final screenWidth = MediaQuery.of(context).size.width;
    if (screenWidth >= 960) {
      return IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              Expanded(child: cards[i]),
              if (i < cards.length - 1) const SizedBox(width: AppSpacing.md),
            ],
          ],
        ),
      );
    }

    if (screenWidth >= 600) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: AppSpacing.md),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    }

    return Column(
      children: [
        for (var i = 0; i < cards.length; i++) ...[
          cards[i],
          if (i < cards.length - 1) const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  Widget _buildTimelineSection(CustomerCottonLotPassport lot, bool isMobile) {
    final stages = lot.stageLogs;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Chain of Custody Timeline',
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (stages.isEmpty)
          Container(
            padding: const EdgeInsets.all(AppSpacing.xl),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.roundedLg,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Text(
              'Initial raw cotton harvest recorded from ${lot.farmOrigin}. Processing logs will appear here as each stage advances.',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 760;
              if (!twoCols) {
                return Column(
                  children: [
                    for (var i = 0; i < stages.length; i++) ...[
                      _StageTimelineCard(
                        stage: stages[i],
                        lotCode: lot.lotCode,
                        defaultFacility: lot.farmOrigin,
                        dateFormat: _dateFormat,
                      ),
                      if (i < stages.length - 1)
                        const SizedBox(height: AppSpacing.md),
                    ],
                  ],
                );
              }

              final rows = <Widget>[];
              for (var i = 0; i < stages.length; i += 2) {
                final first = stages[i];
                final second = (i + 1 < stages.length) ? stages[i + 1] : null;
                rows.add(
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _StageTimelineCard(
                          stage: first,
                          lotCode: lot.lotCode,
                          defaultFacility: lot.farmOrigin,
                          dateFormat: _dateFormat,
                        ),
                      ),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(
                        child: second != null
                            ? _StageTimelineCard(
                                stage: second,
                                lotCode: lot.lotCode,
                                defaultFacility: lot.farmOrigin,
                                dateFormat: _dateFormat,
                              )
                            : const SizedBox.shrink(),
                      ),
                    ],
                  ),
                );
                if (i + 2 < stages.length) {
                  rows.add(const SizedBox(height: AppSpacing.lg));
                }
              }
              return Column(children: rows);
            },
          ),
      ],
    );
  }

  String _formatLotLabel(String raw) {
    final trimmed = raw.trim();
    return trimmed.startsWith('#') ? trimmed.substring(1).trim() : trimmed;
  }

  Widget _buildErrorOrEmptyCard() {
    final searched = _searchedQuery;
    final String title;
    if (searched != null && searched.isNotEmpty) {
      title = 'No traceability record found for Lot #${_formatLotLabel(searched)}';
    } else if (_errorMessage != null && _errorMessage!.contains('Unable to verify')) {
      title = 'Unable to verify traceability record';
    } else {
      title = 'No traceability records found yet';
    }

    final fallbackLot = _fallbackVerifiedLotCode;
    final primaryLabel = fallbackLot != null && fallbackLot.isNotEmpty
        ? 'View Verified Lot #$fallbackLot'
        : 'View Latest Verified Lot';

    return CustomerEmptyStateCard(
      icon: Icons.eco_outlined,
      title: title,
      description:
          'This product or batch code has not been linked to a verified harvest and loom passport yet. Double-check the lot number on your woven care label or inspect a verified batch below.',
      primaryLabel: primaryLabel,
      onPrimaryTap: () {
        if (fallbackLot != null && fallbackLot.isNotEmpty) {
          _lookupController.text = fallbackLot;
          _loadPassport(query: fallbackLot);
        } else {
          _lookupController.clear();
          _loadPassport();
        }
      },
      secondaryLabel: 'Browse Verified Products',
      onSecondaryTap: () => context.go('/products'),
    );
  }
}

class _MetricSummaryCard extends StatelessWidget {
  final String label;
  final String value;
  final String sub;

  const _MetricSummaryCard({
    required this.label,
    required this.value,
    required this.sub,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.titleLarge.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

class _StageTimelineCard extends StatelessWidget {
  final CustomerTraceabilityStage stage;
  final String lotCode;
  final String defaultFacility;
  final DateFormat dateFormat;

  const _StageTimelineCard({
    required this.stage,
    required this.lotCode,
    required this.defaultFacility,
    required this.dateFormat,
  });

  Widget _buildMediaAvatarPlaceholder({required bool isVideoPlaceholder}) {
    final icon = isVideoPlaceholder
        ? Icons.videocam_outlined
        : Icons.photo_outlined;
    return Container(
      color: AppColors.warmCream,
      alignment: Alignment.center,
      child: CircleAvatar(
        radius: 28,
        backgroundColor: AppColors.surface,
        child: Icon(
          icon,
          size: 26,
          color: AppColors.earthBrownDark,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photoUrl = stage.primaryImageUrl;
    final hasPhoto = photoUrl != null && photoUrl.isNotEmpty;
    final videoThumbUrl = stage.videoThumbnailUrl;
    final previewUrl = hasPhoto
        ? AppConfig.resolveMediaUrl(photoUrl)
        : (videoThumbUrl != null ? AppConfig.resolveMediaUrl(videoThumbUrl) : null);

    final badgeLabel = hasPhoto && stage.hasVideo
        ? 'Photo + Video Verified'
        : (!hasPhoto && stage.hasVideo
            ? 'Video Verified'
            : (stage.inspectionResult?.trim().isNotEmpty == true
                ? stage.inspectionResult!
                : 'Verified Stage'));

    final facilityTitle = (stage.facilityName != null &&
            stage.facilityName!.trim().isNotEmpty)
        ? (stage.location != null && stage.location!.trim().isNotEmpty
            ? '${stage.facilityName}, ${stage.location}'
            : stage.facilityName!)
        : defaultFacility;

    final stageNotes = (stage.notes != null && stage.notes!.trim().isNotEmpty)
        ? stage.notes!
        : (stage.completionDate != null
            ? 'Stage completed and verified on ${dateFormat.format(stage.completionDate!)}.'
            : 'Completed with certified organic cotton chain-of-custody verification.');

    final defaultMode = (!hasPhoto && stage.hasVideo) ? 'video' : 'photo';

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.roundedLg,
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push(
          '/traceability/evidence?lot=${Uri.encodeComponent(lotCode)}&stage=${stage.stageOrder}&mode=$defaultMode',
        ),
        borderRadius: AppSpacing.roundedLg,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 200,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  previewUrl != null
                      ? Image.network(
                          previewUrl,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => _buildMediaAvatarPlaceholder(
                            isVideoPlaceholder: !hasPhoto && stage.hasVideo,
                          ),
                        )
                      : _buildMediaAvatarPlaceholder(
                          isVideoPlaceholder: !hasPhoto && stage.hasVideo,
                        ),
                  if (stage.hasVideo)
                    Positioned(
                      top: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: Material(
                        color: AppColors.deepCharcoal.withValues(alpha: 0.85),
                        borderRadius: AppSpacing.roundedFull,
                        child: InkWell(
                          onTap: () => context.push(
                            '/traceability/evidence?lot=${Uri.encodeComponent(lotCode)}&stage=${stage.stageOrder}&mode=video',
                          ),
                          borderRadius: AppSpacing.roundedFull,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.play_circle_fill,
                                  size: 14,
                                  color: AppColors.cottonWhite,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Video',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: AppColors.cottonWhite,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Stage ${stage.stageOrder} · ${stage.stageLabel}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.successLight,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          badgeLabel,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.successDark,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    facilityTitle,
                    style: AppTypography.headlineSmall.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    stageNotes,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
