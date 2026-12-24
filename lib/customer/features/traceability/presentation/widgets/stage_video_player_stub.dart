import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class StageVideoPlayer extends StatelessWidget {
  final String videoUrl;
  final String? posterUrl;
  final bool muted;

  const StageVideoPlayer({
    super.key,
    required this.videoUrl,
    this.posterUrl,
    this.muted = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.deepCharcoal,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (posterUrl != null && posterUrl!.trim().isNotEmpty)
            Image.network(
              posterUrl!,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          Container(
            color: AppColors.deepCharcoal.withValues(alpha: 0.45),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.play_circle_outline,
                  size: 48,
                  color: AppColors.cottonWhite,
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Stage video ready in web player',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.cottonWhite,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
