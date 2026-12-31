import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/network/service_status_provider.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

/// Global top banner overlay showing internet & backend server availability messages.
class ServiceStatusBannerOverlay extends ConsumerWidget {
  final Widget child;

  const ServiceStatusBannerOverlay({super.key, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(serviceStatusProvider);
    final notice = status.activeNotice;

    return Stack(
      children: [
        child,
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: IgnorePointer(
            ignoring: notice == StatusToastType.none,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (widget, animation) {
                    final offset = Tween<Offset>(
                      begin: const Offset(0, -0.35),
                      end: Offset.zero,
                    ).animate(animation);
                    return SlideTransition(
                      position: offset,
                      child: FadeTransition(opacity: animation, child: widget),
                    );
                  },
                  child: notice == StatusToastType.none
                      ? const SizedBox.shrink(key: ValueKey('status-none'))
                      : _StatusNoticePill(
                          key: ValueKey('status-$notice'),
                          notice: notice,
                          isChecking: status.isChecking,
                          onRetry: () => ref
                              .read(serviceStatusProvider.notifier)
                              .checkStatus(),
                          onDismiss: () => ref
                              .read(serviceStatusProvider.notifier)
                              .dismissNotice(),
                        ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _StatusNoticePill extends StatelessWidget {
  final StatusToastType notice;
  final bool isChecking;
  final VoidCallback onRetry;
  final VoidCallback onDismiss;

  const _StatusNoticePill({
    super.key,
    required this.notice,
    required this.isChecking,
    required this.onRetry,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final spec = _NoticeVisualSpec.forNotice(notice);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.md,
        AppSpacing.sm,
        AppSpacing.md,
        0,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Material(
          color: spec.backgroundColor,
          elevation: 6,
          shadowColor: AppColors.deepCharcoal.withValues(alpha: 0.22),
          shape: RoundedRectangleBorder(
            borderRadius: AppSpacing.roundedMd,
            side: BorderSide(color: spec.borderColor, width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: 10,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(spec.icon, size: 18, color: spec.foregroundColor),
                const SizedBox(width: AppSpacing.sm),
                Flexible(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        spec.title,
                        style: AppTypography.labelLarge.copyWith(
                          color: spec.foregroundColor,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (spec.subtitle != null)
                        Text(
                          spec.subtitle!,
                          style: AppTypography.bodySmall.copyWith(
                            color: spec.foregroundColor.withValues(alpha: 0.9),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                if (spec.isErrorState)
                  TextButton(
                    onPressed: isChecking ? null : onRetry,
                    style: TextButton.styleFrom(
                      foregroundColor: spec.foregroundColor,
                      backgroundColor: Colors.white.withValues(alpha: 0.14),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedSm,
                      ),
                    ),
                    child: isChecking
                        ? SizedBox(
                            width: 14,
                            height: 14,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: spec.foregroundColor,
                            ),
                          )
                        : const Text('Retry'),
                  )
                else
                  InkWell(
                    onTap: onDismiss,
                    borderRadius: AppSpacing.roundedFull,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.close,
                        size: 16,
                        color: spec.foregroundColor,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NoticeVisualSpec {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color backgroundColor;
  final Color borderColor;
  final Color foregroundColor;
  final bool isErrorState;

  const _NoticeVisualSpec({
    required this.title,
    this.subtitle,
    required this.icon,
    required this.backgroundColor,
    required this.borderColor,
    required this.foregroundColor,
    required this.isErrorState,
  });

  factory _NoticeVisualSpec.forNotice(StatusToastType notice) {
    switch (notice) {
      case StatusToastType.noInternet:
        return _NoticeVisualSpec(
          title: 'No internet connection available',
          subtitle: 'Check your Wi-Fi or mobile data connection.',
          icon: Icons.wifi_off_rounded,
          backgroundColor: AppColors.errorDark,
          borderColor: AppColors.errorBorder.withValues(alpha: 0.45),
          foregroundColor: AppColors.cottonWhite,
          isErrorState: true,
        );
      case StatusToastType.backOnline:
        return _NoticeVisualSpec(
          title: 'Back online',
          subtitle: 'Internet connection has been restored.',
          icon: Icons.wifi_rounded,
          backgroundColor: AppColors.successDark,
          borderColor: AppColors.successBorder.withValues(alpha: 0.5),
          foregroundColor: AppColors.cottonWhite,
          isErrorState: false,
        );
      case StatusToastType.serverUnavailable:
        return _NoticeVisualSpec(
          title: 'Server is currently unavailable',
          subtitle:
              'Unable to reach KKV Cotton server. Retrying automatically...',
          icon: Icons.cloud_off_rounded,
          backgroundColor: AppColors.deepCharcoal,
          borderColor: AppColors.warningBorder.withValues(alpha: 0.65),
          foregroundColor: AppColors.cottonWhite,
          isErrorState: true,
        );
      case StatusToastType.serverAvailable:
        return _NoticeVisualSpec(
          title: 'Server is available now',
          subtitle: 'Connected to KKV Cotton backend services.',
          icon: Icons.cloud_done_rounded,
          backgroundColor: AppColors.successDark,
          borderColor: AppColors.successBorder.withValues(alpha: 0.5),
          foregroundColor: AppColors.cottonWhite,
          isErrorState: false,
        );
      case StatusToastType.none:
        return const _NoticeVisualSpec(
          title: '',
          icon: Icons.check_circle_outline,
          backgroundColor: AppColors.deepCharcoal,
          borderColor: AppColors.border,
          foregroundColor: AppColors.cottonWhite,
          isErrorState: false,
        );
    }
  }
}
