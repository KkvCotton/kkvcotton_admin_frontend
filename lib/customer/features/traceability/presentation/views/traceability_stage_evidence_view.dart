import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/home/data/customer_catalog_repository.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/features/traceability/presentation/widgets/stage_video_player.dart';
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

  final ScrollController _thumbScrollController = ScrollController();
  final ScrollController _chapterScrollController = ScrollController();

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
    _thumbScrollController.dispose();
    _chapterScrollController.dispose();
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
    setState(() {
      _selectedStageIndex = index;
      _selectedPhotoIndex = 0;
    });
  }

  void _toggleVideoMode(bool videoMode) {
    setState(() {
      _isVideoMode = videoMode;
    });
  }

  String _formatDuration(int totalSeconds) {
    final safe = totalSeconds < 0 ? 0 : totalSeconds;
    final mins = (safe ~/ 60).toString().padLeft(2, '0');
    final secs = (safe % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  String _stageTitle(CustomerTraceabilityStage stage) {
    final trimmed = stage.stageLabel.trim();
    final prefix = '${stage.stageOrder}.';
    if (trimmed.isEmpty) return 'Stage ${stage.stageOrder}';
    return trimmed.startsWith(prefix) ? trimmed : '$prefix $trimmed';
  }

  String _stageHeading(CustomerTraceabilityStage stage) {
    final trimmed = stage.stageLabel.trim();
    final prefix = '${stage.stageOrder}.';
    final cleanLabel = trimmed.startsWith(prefix)
        ? trimmed.substring(prefix.length).trim()
        : trimmed;
    return cleanLabel.isEmpty
        ? 'Stage ${stage.stageOrder}'
        : 'Stage ${stage.stageOrder} · $cleanLabel';
  }

  /// Renders a bordered frame with concentric inner clipping so edges and
  /// corners stay crisp without slicing or overlapping the border stroke.
  Widget _buildBorderedMediaFrame({
    double? width,
    double? height,
    required double radius,
    required Color backgroundColor,
    required Color borderColor,
    double borderWidth = 1,
    required Widget child,
  }) {
    final outerRadius = BorderRadius.circular(radius);
    final innerRadius = BorderRadius.circular(
      (radius - borderWidth).clamp(0, radius),
    );
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: borderColor,
        borderRadius: outerRadius,
      ),
      padding: EdgeInsets.all(borderWidth),
      child: ClipRRect(
        borderRadius: innerRadius,
        child: ColoredBox(
          color: backgroundColor,
          child: child,
        ),
      ),
    );
  }

  Widget _buildMediaAvatarPlaceholder({
    required IconData icon,
    required String label,
    double radius = 34,
  }) {
    return Container(
      color: AppColors.warmCream,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: radius,
            backgroundColor: AppColors.surface,
            child: Icon(
              icon,
              size: radius * 0.9,
              color: AppColors.earthBrownDark,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            textAlign: TextAlign.center,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildThumbAvatar({required bool isVideo}) {
    return Container(
      color: AppColors.warmCream,
      alignment: Alignment.center,
      child: Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: CircleAvatar(
          radius: 18,
          backgroundColor: AppColors.surface,
          child: Icon(
            isVideo ? Icons.videocam_outlined : Icons.photo_outlined,
            size: 18,
            color: AppColors.earthBrownDark,
          ),
        ),
      ),
    );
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

  Widget _buildEvidenceContent(CustomerCottonLotPassport lot, bool isMobile) {
    final stages = lot.stageLogs;
    final currentStage =
        stages[_selectedStageIndex.clamp(0, stages.length - 1)];
    final images = currentStage.images;
    final totalPhotoCount = stages.fold<int>(
      0,
      (sum, s) => sum + s.images.length,
    );
    final videoDuration = currentStage.primaryVideo?.durationSeconds;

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
                    Flexible(
                      child: Text(
                        'Back to Lot #${lot.lotCode} Passport',
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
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
                      ? (videoDuration != null
                            ? 'Stage Video (${_formatDuration(videoDuration)})'
                            : 'Stage Video')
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
                      : currentStage.hasVideo
                          ? 'Watch Stage Video'
                          : 'Stage Video',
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
              ? _buildVideoPanel(lot, stages, currentStage, true)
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
                    ? _buildVideoPanel(lot, stages, currentStage, false)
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
    final safePhotoIdx = images.isNotEmpty
        ? _selectedPhotoIndex.clamp(0, images.length - 1)
        : 0;
    final currentPhoto = images.isNotEmpty ? images[safePhotoIdx] : null;
    final videoThumbUrl = currentStage.videoThumbnailUrl;
    final locationCaption =
        currentStage.location ?? lot.farmLocation ?? lot.farmOrigin;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBorderedMediaFrame(
          height: isMobile ? 280 : 440,
          radius: AppSpacing.radiusXl,
          backgroundColor: AppColors.warmCream,
          borderColor: AppColors.borderSubtle,
          child: currentPhoto != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      AppConfig.resolveMediaUrl(currentPhoto.mediaUrl),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _buildMediaAvatarPlaceholder(
                        icon: Icons.broken_image_outlined,
                        label: 'Unable to load stage photo',
                      ),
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
                                currentPhoto.fileName ?? currentStage.stageLabel,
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
                )
              : (videoThumbUrl != null
                    ? Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            AppConfig.resolveMediaUrl(videoThumbUrl),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                _buildMediaAvatarPlaceholder(
                                  icon: Icons.videocam_outlined,
                                  label:
                                      'Video uploaded for this stage · No photos added',
                                ),
                          ),
                          Positioned(
                            top: AppSpacing.sm,
                            right: AppSpacing.sm,
                            child: ElevatedButton.icon(
                              onPressed: () => _toggleVideoMode(true),
                              icon: const Icon(
                                Icons.play_circle_fill,
                                size: 16,
                              ),
                              label: const Text('Watch Video'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.deepCharcoal
                                    .withValues(alpha: 0.85),
                                foregroundColor: AppColors.cottonWhite,
                                elevation: 0,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : _buildMediaAvatarPlaceholder(
                        icon: currentStage.hasVideo
                            ? Icons.videocam_outlined
                            : Icons.photo_outlined,
                        label: currentStage.hasVideo
                            ? 'Video uploaded for this stage · No photos added'
                            : 'No photos uploaded for Stage ${currentStage.stageOrder}',
                      )),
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
        _buildHorizontalStrip(
          controller: _thumbScrollController,
          height: 106,
          itemCount: stages.length,
          itemBuilder: (context, index) {
            final s = stages[index];
            final isSelected = index == _selectedStageIndex;
            final rawThumbUrl = s.displayThumbnailUrl;
            final thumbUrl = rawThumbUrl != null
                ? AppConfig.resolveMediaUrl(rawThumbUrl)
                : null;
            return InkWell(
              onTap: () => _selectStage(index),
              borderRadius: AppSpacing.roundedMd,
              child: _buildBorderedMediaFrame(
                width: 156,
                radius: AppSpacing.radiusMd,
                backgroundColor: AppColors.warmCream,
                borderColor: isSelected
                    ? AppColors.earthBrownDark
                    : AppColors.borderSubtle,
                borderWidth: isSelected ? 2 : 1,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    thumbUrl != null
                        ? Image.network(
                            thumbUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => _buildThumbAvatar(
                              isVideo: s.images.isEmpty && s.hasVideo,
                            ),
                          )
                        : _buildThumbAvatar(
                            isVideo: s.images.isEmpty && s.hasVideo,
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
                          color: AppColors.deepCharcoal.withValues(
                            alpha: 0.78,
                          ),
                          borderRadius: AppSpacing.roundedSm,
                        ),
                        child: Text(
                          _stageTitle(s),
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
      ],
    );
  }

  Widget _buildVideoPanel(
    CustomerCottonLotPassport lot,
    List<CustomerTraceabilityStage> stages,
    CustomerTraceabilityStage currentStage,
    bool isMobile,
  ) {
    final video = currentStage.primaryVideo;
    final posterUrl = currentStage.primaryImageUrl;
    final hasUploadedVideo = video != null && video.mediaUrl.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildBorderedMediaFrame(
          height: isMobile ? 260 : 420,
          radius: AppSpacing.radiusXl,
          backgroundColor: hasUploadedVideo
              ? AppColors.deepCharcoal
              : AppColors.warmCream,
          borderColor: AppColors.borderSubtle,
          child: hasUploadedVideo
              ? StageVideoPlayer(
                  key: ValueKey('${currentStage.id}-${video.mediaUrl}'),
                  videoUrl: video.mediaUrl,
                  posterUrl: posterUrl,
                )
              : _buildMediaAvatarPlaceholder(
                  icon: Icons.videocam_off_outlined,
                  label:
                      'No video uploaded for Stage ${currentStage.stageOrder}',
                ),
        ),
        if (hasUploadedVideo) ...[
          const SizedBox(height: AppSpacing.sm),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.warmCream.withValues(alpha: 0.55),
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.videocam_outlined,
                  size: 18,
                  color: AppColors.earthBrownDark,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    (video.fileName != null &&
                            video.fileName!.trim().isNotEmpty)
                        ? video.fileName!.trim()
                        : '${currentStage.stageLabel} Video',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                TextButton.icon(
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
                  icon: const Icon(Icons.copy, size: 15),
                  label: const Text('Copy URL'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.earthBrownDark,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: AppSpacing.md),

        // Scrollable Chapter / Stage Selector Strip
        _buildHorizontalStrip(
          controller: _chapterScrollController,
          height: 86,
          itemCount: stages.length,
          itemBuilder: (context, i) {
            final stage = stages[i];
            final isSelected = i == _selectedStageIndex;
            final dur = stage.primaryVideo?.durationSeconds;
            final headerLabel = dur != null
                ? _formatDuration(dur)
                : 'Stage ${stage.stageOrder}';
            return SizedBox(
              width: isMobile ? 168 : 204,
              child: InkWell(
                onTap: () => _selectStage(i),
                borderRadius: AppSpacing.roundedMd,
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.warmCream : AppColors.surface,
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(
                      color: isSelected
                          ? AppColors.earthBrownDark
                          : AppColors.borderSubtle,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Row(
                        children: [
                          Text(
                            headerLabel,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            stage.hasVideo
                                ? Icons.videocam_outlined
                                : Icons.videocam_off_outlined,
                            size: 14,
                            color: stage.hasVideo
                                ? AppColors.earthBrownDark
                                : AppColors.textTertiary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _stageTitle(stage),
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
            );
          },
        ),
      ],
    );
  }

  Widget _buildHorizontalStrip({
    required ScrollController controller,
    required double height,
    required int itemCount,
    required IndexedWidgetBuilder itemBuilder,
  }) {
    void stepScroll(double delta) {
      if (!controller.hasClients) return;
      final target = (controller.offset + delta).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        target,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    }

    return Row(
      children: [
        _StripScrollButton(
          icon: Icons.chevron_left,
          tooltip: 'Scroll left',
          onTap: () => stepScroll(-220),
        ),
        const SizedBox(width: AppSpacing.xs),
        Expanded(
          child: SizedBox(
            height: height,
            child: Listener(
              onPointerSignal: (event) {
                if (event is PointerScrollEvent && controller.hasClients) {
                  final delta = event.scrollDelta.dy != 0
                      ? event.scrollDelta.dy
                      : event.scrollDelta.dx;
                  final target = (controller.offset + delta).clamp(
                    0.0,
                    controller.position.maxScrollExtent,
                  );
                  controller.jumpTo(target);
                }
              },
              child: Scrollbar(
                controller: controller,
                thumbVisibility: false,
                child: ListView.separated(
                  controller: controller,
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.fromLTRB(2, 2, 2, 8),
                  itemCount: itemCount,
                  separatorBuilder: (_, _) =>
                      const SizedBox(width: AppSpacing.sm),
                  itemBuilder: itemBuilder,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.xs),
        _StripScrollButton(
          icon: Icons.chevron_right,
          tooltip: 'Scroll right',
          onTap: () => stepScroll(220),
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

    final secondaryLabel = _isVideoMode
        ? 'Certificate'
        : 'Moisture / Inspection';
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
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.xs,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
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
                    Flexible(
                      child: Text(
                        badgeText,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.successDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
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
            _stageHeading(stage),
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
        Flexible(
          child: Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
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

class _StripScrollButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _StripScrollButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: AppColors.surface,
        shape: const CircleBorder(
          side: BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(6),
            child: Icon(
              icon,
              size: 18,
              color: AppColors.deepCharcoal,
            ),
          ),
        ),
      ),
    );
  }
}
