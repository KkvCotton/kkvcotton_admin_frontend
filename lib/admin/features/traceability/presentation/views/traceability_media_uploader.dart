import 'dart:typed_data';
import 'dart:ui' show PathMetric;
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/models/traceability_model.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class TraceabilityMediaUploaderCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final String photosTitle;
  final String photosSubtitle;
  final String photoBadgeText;
  final String videoTitle;
  final String videoSubtitle;
  final List<TraceabilityMediaItemModel> items;
  final ValueChanged<List<TraceabilityMediaItemModel>> onChanged;
  final Future<String> Function(Uint8List bytes, String fileName) onUpload;
  final int maxPhotos;
  final int maxPhotoBytes;
  final int maxVideoBytes;

  const TraceabilityMediaUploaderCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.photosTitle,
    required this.photosSubtitle,
    this.photoBadgeText = 'Attached',
    required this.videoTitle,
    required this.videoSubtitle,
    required this.items,
    required this.onChanged,
    required this.onUpload,
    this.maxPhotos = 5,
    this.maxPhotoBytes = 5 * 1024 * 1024,
    this.maxVideoBytes = 50 * 1024 * 1024,
  });

  @override
  State<TraceabilityMediaUploaderCard> createState() =>
      _TraceabilityMediaUploaderCardState();
}

class _TraceabilityMediaUploaderCardState
    extends State<TraceabilityMediaUploaderCard> {
  bool _isUploadingPhotos = false;
  bool _isUploadingVideo = false;

  Future<void> _pickAndUploadPhotos() async {
    final currentImages = widget.items.where((m) => m.isImage).toList();
    if (currentImages.length >= widget.maxPhotos) {
      _showSnack(
        'Maximum of ${widget.maxPhotos} photos reached.',
        isError: false,
      );
      return;
    }

    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      allowMultiple: true,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    setState(() => _isUploadingPhotos = true);
    final updated = List<TraceabilityMediaItemModel>.from(widget.items);

    try {
      for (final file in result.files) {
        if (updated.where((m) => m.isImage).length >= widget.maxPhotos) {
          _showSnack(
            'Only up to ${widget.maxPhotos} photos can be attached.',
            isError: false,
          );
          break;
        }
        if (file.bytes == null) continue;
        if (file.size > widget.maxPhotoBytes) {
          _showSnack(
            '${file.name} exceeds the ${(widget.maxPhotoBytes / (1024 * 1024)).round()} MB photo limit.',
            isError: true,
          );
          continue;
        }

        final url = await widget.onUpload(file.bytes!, file.name);
        if (url.isNotEmpty) {
          updated.add(
            TraceabilityMediaItemModel(
              mediaType: 'IMAGE',
              fileUrl: url,
              fileName: file.name,
              fileSizeBytes: file.size,
              displayOrder: updated.length,
            ),
          );
        }
      }
      widget.onChanged(updated);
    } catch (e) {
      _showSnack('Photo upload failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isUploadingPhotos = false);
    }
  }

  Future<void> _pickAndUploadVideo() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp4', 'webm', 'mov'],
      allowMultiple: false,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    final file = result.files.single;
    if (file.bytes == null) return;

    if (file.size > widget.maxVideoBytes) {
      _showSnack(
        '${file.name} exceeds the ${(widget.maxVideoBytes / (1024 * 1024)).round()} MB video limit.',
        isError: true,
      );
      return;
    }

    setState(() => _isUploadingVideo = true);
    try {
      final url = await widget.onUpload(file.bytes!, file.name);
      if (url.isNotEmpty) {
        final updated = widget.items.where((m) => m.isImage).toList();
        updated.add(
          TraceabilityMediaItemModel(
            mediaType: 'VIDEO',
            fileUrl: url,
            fileName: file.name,
            fileSizeBytes: file.size,
            displayOrder: updated.length,
          ),
        );
        widget.onChanged(updated);
      }
    } catch (e) {
      _showSnack('Video upload failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isUploadingVideo = false);
    }
  }

  void _removeItem(int index) {
    final updated = List<TraceabilityMediaItemModel>.from(widget.items)
      ..removeAt(index);
    widget.onChanged(updated);
  }

  void _showSnack(String msg, {required bool isError}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppColors.error : AppColors.warning,
        content: Text(msg),
      ),
    );
  }

  String _formatFileSize(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(0)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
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
            widget.title,
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.subtitle,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 18),
          LayoutBuilder(
            builder: (context, constraints) {
              final isSideBySide = constraints.maxWidth >= 520;
              final photoDropzone = _UploadDropzone(
                icon: Icons.add_photo_alternate_outlined,
                title: widget.photosTitle,
                subtitle: widget.photosSubtitle,
                isLoading: _isUploadingPhotos,
                onTap: _isUploadingPhotos ? null : _pickAndUploadPhotos,
              );
              final videoDropzone = _UploadDropzone(
                icon: Icons.video_call_outlined,
                title: widget.videoTitle,
                subtitle: widget.videoSubtitle,
                isLoading: _isUploadingVideo,
                onTap: _isUploadingVideo ? null : _pickAndUploadVideo,
              );

              if (isSideBySide) {
                return Row(
                  children: [
                    Expanded(child: photoDropzone),
                    const SizedBox(width: 14),
                    Expanded(child: videoDropzone),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  photoDropzone,
                  const SizedBox(height: 12),
                  videoDropzone,
                ],
              );
            },
          ),
          if (widget.items.isNotEmpty) ...[
            const SizedBox(height: 14),
            LayoutBuilder(
              builder: (context, constraints) {
                final twoCols = constraints.maxWidth >= 520;
                final chipWidth = twoCols
                    ? (constraints.maxWidth - 14) / 2
                    : constraints.maxWidth;

                return Wrap(
                  spacing: 14,
                  runSpacing: 10,
                  children: [
                    for (int i = 0; i < widget.items.length; i++)
                      SizedBox(
                        width: chipWidth,
                        child: _AttachedMediaTile(
                          item: widget.items[i],
                          sizeText: _formatFileSize(
                            widget.items[i].fileSizeBytes,
                          ),
                          badgeText: widget.items[i].isImage
                              ? widget.photoBadgeText
                              : null,
                          onRemove: () => _removeItem(i),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _UploadDropzone extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool isLoading;
  final VoidCallback? onTap;

  const _UploadDropzone({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.isLoading,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedLg,
      child: CustomPaint(
        painter: _DashedBorderPainter(
          color: AppColors.naturalBeige,
          strokeWidth: 1.3,
          radius: 10,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          decoration: BoxDecoration(
            color: AppColors.warmCream.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (isLoading)
                const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: AppColors.earthBrown,
                  ),
                )
              else
                Icon(icon, size: 24, color: AppColors.deepCharcoal),
              const SizedBox(height: 10),
              Text(
                isLoading ? 'Uploading...' : title,
                style: AppTypography.titleSmall.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.deepCharcoal,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: AppTypography.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttachedMediaTile extends StatelessWidget {
  final TraceabilityMediaItemModel item;
  final String sizeText;
  final String? badgeText;
  final VoidCallback onRemove;

  const _AttachedMediaTile({
    required this.item,
    required this.sizeText,
    this.badgeText,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final metaParts = <String>[
      if (sizeText.isNotEmpty) sizeText,
      if (badgeText != null && badgeText!.isNotEmpty) badgeText!,
    ];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        children: [
          Icon(
            item.isVideo
                ? Icons.smart_display_outlined
                : Icons.photo_outlined,
            size: 18,
            color: AppColors.earthBrown,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item.fileName,
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (metaParts.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    metaParts.join(' · '),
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
          IconButton(
            onPressed: onRemove,
            icon: const Icon(
              Icons.close,
              size: 16,
              color: AppColors.error,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            tooltip: 'Remove attachment',
          ),
        ],
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double radius;

  _DashedBorderPainter({
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);

    const double dashWidth = 5.0;
    const double dashSpace = 4.0;
    for (final PathMetric metric in path.computeMetrics()) {
      double distance = 0.0;
      while (distance < metric.length) {
        final double next = (distance + dashWidth).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashWidth + dashSpace;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedBorderPainter oldDelegate) {
    return oldDelegate.color != color ||
        oldDelegate.strokeWidth != strokeWidth ||
        oldDelegate.radius != radius;
  }
}
