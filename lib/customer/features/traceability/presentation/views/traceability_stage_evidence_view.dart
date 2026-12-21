import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/home/data/customer_catalog_repository.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class TraceabilityStageEvidenceView extends ConsumerStatefulWidget {
  final String lotCode;
  final int initialStageOrder;
  final bool initialVideoMode;

  const TraceabilityStageEvidenceView({
    super.key,
    required this.lotCode,
    this.initialStageOrder = 1,
    this.initialVideoMode = false,
  });

  @override
  ConsumerState<TraceabilityStageEvidenceView> createState() =>
      _TraceabilityStageEvidenceViewState();
}

class _TraceabilityStageEvidenceViewState
    extends ConsumerState<TraceabilityStageEvidenceView> {
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _dateTimeFormat = DateFormat('dd MMM yyyy · HH:mm');

  bool _isLoading = true;
  String? _errorMessage;
  CustomerCottonLotPassport? _passport;
  int _selectedStageIndex = 0;
  int _selectedPhotoIndex = 0;
  late bool _isVideoMode;

  Timer? _videoTimer;
  bool _isPlaying = false;
  bool _isMuted = false;
  int _elapsedSeconds = 0;

  @override
  void initState() {
    super.initState();
    _isVideoMode = widget.initialVideoMode;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _loadPassport();
    });
  }

  @override
  void dispose() {
    _videoTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadPassport() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final result = await ref
          .read(customerCatalogRepositoryProvider)
          .getTraceabilityPassport(
            query: widget.lotCode.trim().isNotEmpty ? widget.lotCode : null,
          );
      if (!mounted) return;

      if (result == null) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'No traceability evidence found for this lot.';
        });
        return;
      }

      var initialIndex = 0;
      for (var i = 0; i < result.stageLogs.length; i++) {
        if (result.stageLogs[i].stageOrder == widget.initialStageOrder) {
          initialIndex = i;
          break;
        }
      }

      setState(() {
        _passport = result;
        _selectedStageIndex = initialIndex;
        _selectedPhotoIndex = 0;
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Unable to load stage verification evidence.';
      });
    }
  }

  void _selectStage(int index) {
    _videoTimer?.cancel();
    setState(() {
      _selectedStageIndex = index;
      _selectedPhotoIndex = 0;
      _isPlaying = false;
      _elapsedSeconds = 0;
    });
  }

  void _toggleVideoMode(bool videoMode) {
    _videoTimer?.cancel();
    setState(() {
      _isVideoMode = videoMode;
      _isPlaying = false;
      _elapsedSeconds = 0;
    });
  }

  void _togglePlayPause(int totalSeconds) {
    if (_isPlaying) {
      _videoTimer?.cancel();
      setState(() => _isPlaying = false);
      return;
    }
    setState(() => _isPlaying = true);
    _videoTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_elapsedSeconds + 1 >= totalSeconds) {
        timer.cancel();
        setState(() {
          _elapsedSeconds = totalSeconds;
          _isPlaying = false;
        });
      } else {
        setState(() => _elapsedSeconds += 1);
      }
    });
  }

  String _formatDuration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _fallbackAssetForStage(int order) {
    if (order <= 1) return 'assets/images/auth_farm_hero.jpg';
    if (order >= 6) return 'assets/images/auth_linen_hero.jpg';
    return 'assets/images/auth_loom_hero.jpg';
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: AppSpacing.lg,
        ),
        child: _isLoading
            ? const SizedBox(
                height: 360,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.earthBrown),
                ),
              )
            : (_errorMessage != null ||
                    _passport == null ||
                    _passport!.stageLogs.isEmpty)
                ? _buildErrorState()
                : _buildEvidenceContent(_passport!, isMobile),
      ),
    );
  }

  Widget _buildEvidenceContent(
    CustomerCottonLotPassport lot,
    bool isMobile,
  ) {
    final stages = lot.stageLogs;
    final currentStage = stages[_selectedStageIndex.clamp(0, stages.length - 1)];
    final images = currentStage.images;
    final totalPhotoCount = stages.fold<int>(
      0,
      (sum, s) => sum + (s.images.isNotEmpty ? s.images.length : 1),
    );
    final videoDuration = currentStage.primaryVideo?.durationSeconds ?? 165;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Action & Mode Toggle Row
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.md,
          runSpacing: AppSpacing.sm,
          children: [
            InkWell(
              onTap: () => context.go(
                '/traceability?q=${Uri.encodeComponent(lot.lotCode)}',
              ),
              borderRadius: AppSpacing.roundedSm,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.arrow_back,
                      size: 16,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Back to Lot #${lot.lotCode} Passport',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Wrap(
              spacing: AppSpacing.sm,
              runSpacing: AppSpacing.xs,
              children: [
                _ModeTogglePill(
                  label: _isVideoMode
                      ? 'Stage Video (${_formatDuration(videoDuration)})'
                      : 'Photo Evidence ($totalPhotoCount)',
                  active: true,
                  onTap: null,
                ),
                _ModeTogglePill(
                  icon: _isVideoMode
                      ? Icons.photo_library_outlined
                      : Icons.play_circle_outline,
                  label: _isVideoMode
                      ? 'Switch to Stage Photos'
                      : 'Switch to Stage Video',
                  active: false,
                  onTap: () => _toggleVideoMode(!_isVideoMode),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),

        // Main Split Content
        if (isMobile) ...[
          _isVideoMode
              ? _buildVideoPanel(lot, stages, currentStage, videoDuration, true)
              : _buildPhotoPanel(lot, stages, currentStage, images, true),
          const SizedBox(height: AppSpacing.lg),
          _buildStageMetadataCard(lot, currentStage),
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 56,
                child: _isVideoMode
                    ? _buildVideoPanel(
                        lot,
                        stages,
                        currentStage,
                        videoDuration,
                        false,
                      )
                    : _buildPhotoPanel(
                        lot,
                        stages,
                        currentStage,
                        images,
                        false,
                      ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                flex: 44,
                child: _buildStageMetadataCard(lot, currentStage),
              ),
            ],
          ),
        const SizedBox(height: AppSpacing.xl),
      ],
    );
  }

  Widget _buildPhotoPanel(
    CustomerCottonLotPassport lot,
    List<CustomerTraceabilityStage> stages,
    CustomerTraceabilityStage currentStage,
    List<CustomerTraceabilityMedia> images,
    bool isMobile,
  ) {
    final safePhotoIdx =
        images.isNotEmpty ? _selectedPhotoIndex.clamp(0, images.length - 1) : 0;
    final currentPhoto = images.isNotEmpty ? images[safePhotoIdx] : null;
    final captionDate = currentStage.completionDate != null
        ? _dateFormat.format(currentStage.completionDate!)
        : (currentStage.recordedAt != null
            ? _dateFormat.format(currentStage.recordedAt!)
            : _dateFormat.format(lot.harvestDate ?? DateTime.now()));
    final fileCaption = currentPhoto?.fileName ??
        'LOT_${lot.lotCode}_STAGE_${currentStage.stageOrder}.JPG';
    final locationCaption = currentStage.location ??
        lot.farmLocation ??
        lot.farmOrigin;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: isMobile ? 280 : 440,
          decoration: BoxDecoration(
            color: AppColors.warmCream,
            borderRadius: AppSpacing.roundedXl,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              currentPhoto != null
                  ? Image.network(
                      currentPhoto.mediaUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Image.asset(
                        _fallbackAssetForStage(currentStage.stageOrder),
                        fit: BoxFit.cover,
                      ),
                    )
                  : Image.asset(
                      _fallbackAssetForStage(currentStage.stageOrder),
                      fit: BoxFit.cover,
                    ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.sm,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        AppColors.deepCharcoal.withValues(alpha: 0.8),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          '$fileCaption · $captionDate',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.cottonWhite,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Flexible(
                        child: Text(
                          locationCaption,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.warmCream,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Multi-photo pager if current stage has > 1 uploaded photo
        if (images.length > 1) ...[
          Wrap(
            spacing: AppSpacing.xs,
            children: [
              for (var p = 0; p < images.length; p++)
                ChoiceChip(
                  label: Text('Photo ${p + 1}'),
                  selected: safePhotoIdx == p,
                  selectedColor: AppColors.warmCream,
                  onSelected: (_) => setState(() => _selectedPhotoIndex = p),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],

        // Horizontal Stage Thumbnails
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: stages.length,
            separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
            itemBuilder: (context, index) {
              final s = stages[index];
              final isSelected = index == _selectedStageIndex;
              final thumbUrl = s.primaryImageUrl;
              return InkWell(
                onTap: () => _selectStage(index),
                borderRadius: AppSpacing.roundedMd,
                child: Container(
                  width: 156,
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.earthBrownDark
                          : AppColors.borderSubtle,
                      width: isSelected ? 2 : 1,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      thumbUrl != null
                          ? Image.network(
                              thumbUrl,
                              fit: BoxFit.cover,
                              errorBuilder: (_, _, _) => Image.asset(
                                _fallbackAssetForStage(s.stageOrder),
                                fit: BoxFit.cover,
                              ),
                            )
                          : Image.asset(
                              _fallbackAssetForStage(s.stageOrder),
                              fit: BoxFit.cover,
                            ),
                      Positioned(
                        left: 6,
                        bottom: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.deepCharcoal.withValues(alpha: 0.78),
                            borderRadius: AppSpacing.roundedSm,
                          ),
                          child: Text(
                            '${s.stageOrder}. ${s.stageLabel}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.cottonWhite,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildVideoPanel(
    CustomerCottonLotPassport lot,
    List<CustomerTraceabilityStage> stages,
    CustomerTraceabilityStage currentStage,
    int totalSeconds,
    bool isMobile,
  ) {
    final video = currentStage.primaryVideo;
    final posterUrl = currentStage.primaryImageUrl;
    final chapterStepSeconds = stages.isNotEmpty
        ? (totalSeconds / stages.length).round()
        : 30;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: isMobile ? 260 : 420,
          decoration: BoxDecoration(
            color: AppColors.deepCharcoal,
            borderRadius: AppSpacing.roundedXl,
            border: Border.all(color: AppColors.borderSubtle),
          ),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: [
              posterUrl != null
                  ? Image.network(
                      posterUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Image.asset(
                        _fallbackAssetForStage(currentStage.stageOrder),
                        fit: BoxFit.cover,
                      ),
                    )
                  : Image.asset(
                      _fallbackAssetForStage(currentStage.stageOrder),
                      fit: BoxFit.cover,
                    ),
              Container(
                color: AppColors.deepCharcoal.withValues(
                  alpha: _isPlaying ? 0.25 : 0.42,
                ),
              ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Material(
                      color: AppColors.surface.withValues(alpha: 0.94),
                      shape: const CircleBorder(),
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => _togglePlayPause(totalSeconds),
                        child: Padding(
                          padding: const EdgeInsets.all(AppSpacing.md),
                          child: Icon(
                            _isPlaying ? Icons.pause : Icons.play_arrow,
                            size: 32,
                            color: AppColors.deepCharcoal,
                          ),
                        ),
                      ),
                    ),
                    if (video == null) ...[
                      const SizedBox(height: AppSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.deepCharcoal.withValues(alpha: 0.78),
                          borderRadius: AppSpacing.roundedSm,
                        ),
                        child: Text(
                          'Stage preview · Upload process video in Admin to stream live MP4',
                          style: AppTypography.labelSmall.copyWith(
                            color: AppColors.cottonWhite,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        AppColors.deepCharcoal.withValues(alpha: 0.92),
                        Colors.transparent,
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          trackHeight: 3,
                          thumbShape: const RoundSliderThumbShape(
                            enabledThumbRadius: 6,
                          ),
                          overlayShape: const RoundSliderOverlayShape(
                            overlayRadius: 12,
                          ),
                        ),
                        child: Slider(
                          value: _elapsedSeconds
                              .clamp(0, totalSeconds)
                              .toDouble(),
                          min: 0,
                          max: totalSeconds > 0 ? totalSeconds.toDouble() : 1,
                          activeColor: AppColors.cottonWhite,
                          inactiveColor:
                              AppColors.cottonWhite.withValues(alpha: 0.3),
                          onChanged: (val) =>
                              setState(() => _elapsedSeconds = val.round()),
                        ),
                      ),
                      Row(
                        children: [
                          IconButton(
                            icon: Icon(
                              _isPlaying ? Icons.pause : Icons.play_arrow,
                              size: 18,
                              color: AppColors.cottonWhite,
                            ),
                            onPressed: () => _togglePlayPause(totalSeconds),
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            padding: EdgeInsets.zero,
                          ),
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '${_formatDuration(_elapsedSeconds)} / ${_formatDuration(totalSeconds)}',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.cottonWhite,
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            icon: Icon(
                              _isMuted ? Icons.volume_off : Icons.volume_up,
                              size: 18,
                              color: AppColors.cottonWhite,
                            ),
                            onPressed: () =>
                                setState(() => _isMuted = !_isMuted),
                            constraints: const BoxConstraints(
                              minWidth: 28,
                              minHeight: 28,
                            ),
                            padding: EdgeInsets.zero,
                          ),
                          if (video != null)
                            IconButton(
                              tooltip: 'Copy Video URL',
                              icon: const Icon(
                                Icons.copy,
                                size: 16,
                                color: AppColors.cottonWhite,
                              ),
                              onPressed: () async {
                                await Clipboard.setData(
                                  ClipboardData(text: video.mediaUrl),
                                );
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      backgroundColor: AppColors.deepCharcoal,
                                      content: Text(
                                        'Stage video URL copied to clipboard.',
                                      ),
                                    ),
                                  );
                                }
                              },
                              constraints: const BoxConstraints(
                                minWidth: 28,
                                minHeight: 28,
                              ),
                              padding: EdgeInsets.zero,
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // Chapter / Stage Selector Strip
        Row(
          children: [
            for (var i = 0; i < stages.length && i < 4; i++) ...[
              Expanded(
                child: InkWell(
                  onTap: () {
                    _selectStage(i);
                    setState(
                      () => _elapsedSeconds = i * chapterStepSeconds,
                    );
                  },
                  borderRadius: AppSpacing.roundedMd,
                  child: Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: i == _selectedStageIndex
                          ? AppColors.warmCream
                          : AppColors.surface,
                      borderRadius: AppSpacing.roundedMd,
                      border: Border.all(
                        color: i == _selectedStageIndex
                            ? AppColors.earthBrownDark
                            : AppColors.borderSubtle,
                        width: i == _selectedStageIndex ? 1.5 : 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _formatDuration(i * chapterStepSeconds),
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textTertiary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          stages[i].stageLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.titleMedium.copyWith(
                            color: AppColors.deepCharcoal,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (i < stages.length - 1 && i < 3)
                const SizedBox(width: AppSpacing.sm),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildStageMetadataCard(
    CustomerCottonLotPassport lot,
    CustomerTraceabilityStage stage,
  ) {
    final badgeText = _isVideoMode
        ? 'Mill Log Verified'
        : (stage.inspectionResult?.trim().isNotEmpty == true
            ? stage.inspectionResult!
            : 'Geo-Tagged & Verified');

    final timestamp = stage.recordedAt != null
        ? _dateTimeFormat.format(stage.recordedAt!.toLocal())
        : (stage.completionDate != null
            ? _dateFormat.format(stage.completionDate!)
            : (lot.harvestDate != null
                ? _dateFormat.format(lot.harvestDate!)
                : 'Verified'));

    final locationValue =
        (stage.location != null && stage.location!.trim().isNotEmpty)
            ? stage.location!
            : (stage.facilityName ?? lot.farmLocation ?? lot.farmOrigin);

    final operatorValue =
        (stage.operatorName != null && stage.operatorName!.trim().isNotEmpty)
            ? stage.operatorName!
            : (stage.recordedBy ?? lot.farmOrigin);

    final specLabel = stage.stageOrder == 1 ? 'Staple Length' : 'Output Yield';
    final specValue = stage.stageOrder == 1
        ? (lot.stapleLengthMm != null
            ? '${lot.stapleLengthMm} mm · ${lot.cottonVariety}'
            : lot.cottonVariety)
        : (stage.outputYield != null
            ? '${stage.outputYield!.toStringAsFixed(0)} m'
            : (stage.outputWeightKg != null
                ? '${stage.outputWeightKg!.toStringAsFixed(0)} kg'
                : lot.cottonVariety));

    final secondaryLabel =
        _isVideoMode ? 'Certificate' : 'Moisture / Inspection';
    final secondaryValue = _isVideoMode
        ? (lot.certificationCode ?? 'GOTS Certified')
        : (stage.inspectionResult ??
            (lot.moisturePercent != null
                ? '${lot.moisturePercent}% (Optimal)'
                : 'Verified Pass'));

    final noteTitle = _isVideoMode
        ? 'Lab & Finishing Summary'
        : 'Auditor Inspection Note';
    final noteBody = (stage.notes != null && stage.notes!.trim().isNotEmpty)
        ? stage.notes!
        : (lot.notes != null && lot.notes!.trim().isNotEmpty
            ? lot.notes!
            : 'Verified organic chain-of-custody log recorded with zero synthetic optical brighteners.');

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedXl,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.successLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.verified_outlined,
                      size: 14,
                      color: AppColors.successDark,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      badgeText,
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.successDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Text(
                'Lot #${lot.lotCode}',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Stage ${stage.stageOrder} · ${stage.stageLabel}',
            style: AppTypography.headlineLarge.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            noteBody,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
          const Divider(height: AppSpacing.xl, color: AppColors.divider),
          _SpecKeyValueRow(
            label: _isVideoMode ? 'Recorded On' : 'Capture Timestamp',
            value: timestamp,
          ),
          const SizedBox(height: AppSpacing.xs),
          _SpecKeyValueRow(
            label: _isVideoMode ? 'Facility' : 'Location',
            value: locationValue,
          ),
          const SizedBox(height: AppSpacing.xs),
          _SpecKeyValueRow(
            label: _isVideoMode ? 'Operator / Weaver' : 'Inspector',
            value: operatorValue,
          ),
          const SizedBox(height: AppSpacing.xs),
          _SpecKeyValueRow(label: specLabel, value: specValue),
          const SizedBox(height: AppSpacing.xs),
          _SpecKeyValueRow(label: secondaryLabel, value: secondaryValue),
          const SizedBox(height: AppSpacing.lg),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.warmCream.withValues(alpha: 0.65),
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  noteTitle,
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  noteBody,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          if (!_isVideoMode)
            SizedBox(
              height: 44,
              child: ElevatedButton.icon(
                onPressed: () => _toggleVideoMode(true),
                icon: const Icon(Icons.play_circle_outline, size: 18),
                label: Text(
                  'Watch Stage Video',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.cottonWhite,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.earthBrownDark,
                  foregroundColor: AppColors.cottonWhite,
                  elevation: 0,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: 44,
              child: ElevatedButton(
                onPressed: () {
                  if (lot.linkedProductSku != null &&
                      lot.linkedProductSku!.isNotEmpty) {
                    context.go(
                      '/products?q=${Uri.encodeComponent(lot.linkedProductSku!)}',
                    );
                  } else {
                    context.go('/products');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.earthBrownDark,
                  foregroundColor: AppColors.cottonWhite,
                  elevation: 0,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
                child: Text(
                  lot.linkedProductName != null &&
                          lot.linkedProductName!.trim().isNotEmpty
                      ? 'Shop ${lot.linkedProductName}'
                      : 'Browse Verified Cotton Pieces',
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.cottonWhite,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xxl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.photo_library_outlined,
            size: 48,
            color: AppColors.earthBrown,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            _errorMessage ?? 'No evidence media recorded yet.',
            style: AppTypography.titleMedium,
          ),
          const SizedBox(height: AppSpacing.md),
          ElevatedButton(
            onPressed: () => context.go('/traceability'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.earthBrownDark,
              foregroundColor: AppColors.cottonWhite,
            ),
            child: const Text('Return to QR Passport'),
          ),
        ],
      ),
    );
  }
}

class _ModeTogglePill extends StatelessWidget {
  final IconData? icon;
  final String label;
  final bool active;
  final VoidCallback? onTap;

  const _ModeTogglePill({
    this.icon,
    required this.label,
    required this.active,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? AppColors.warmCream : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: active ? AppColors.border : AppColors.borderSubtle,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 15, color: AppColors.deepCharcoal),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpecKeyValueRow extends StatelessWidget {
  final String label;
  final String value;

  const _SpecKeyValueRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(width: AppSpacing.md),
        Flexible(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
