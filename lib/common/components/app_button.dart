import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

enum AppButtonVariant { primary, secondary, outline, danger, text }

class AppButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final AppButtonVariant variant;
  final IconData? icon;
  final bool isLoading;
  final double? width;
  final double height;
  final EdgeInsetsGeometry? padding;

  const AppButton({
    super.key,
    required this.text,
    required this.onPressed,
    this.variant = AppButtonVariant.primary,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = 42,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    Widget child = Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (isLoading) ...[
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              valueColor: AlwaysStoppedAnimation<Color>(_getTextColor()),
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
        ] else if (icon != null) ...[
          Icon(icon, size: 18, color: _getTextColor()),
          const SizedBox(width: AppSpacing.sm),
        ],
        Text(
          text,
          style: AppTypography.labelLarge.copyWith(color: _getTextColor()),
        ),
      ],
    );

    Widget buttonWidget;

    switch (variant) {
      case AppButtonVariant.primary:
        buttonWidget = ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.earthBrown,
            foregroundColor: AppColors.cottonWhite,
            disabledBackgroundColor: AppColors.earthBrown.withValues(alpha: 0.5),
            minimumSize: Size(width ?? 0, height),
            padding: padding,
            shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
            elevation: 0,
          ),
          child: child,
        );
        break;

      case AppButtonVariant.secondary:
        buttonWidget = ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.warmCream,
            foregroundColor: AppColors.deepCharcoal,
            disabledBackgroundColor: AppColors.warmCream.withValues(alpha: 0.5),
            minimumSize: Size(width ?? 0, height),
            padding: padding,
            shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
            elevation: 0,
          ),
          child: child,
        );
        break;

      case AppButtonVariant.outline:
        buttonWidget = OutlinedButton(
          onPressed: isLoading ? null : onPressed,
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.deepCharcoal,
            side: const BorderSide(color: AppColors.border, width: 1),
            minimumSize: Size(width ?? 0, height),
            padding: padding,
            shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
          ),
          child: child,
        );
        break;

      case AppButtonVariant.danger:
        buttonWidget = ElevatedButton(
          onPressed: isLoading ? null : onPressed,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.error,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.error.withValues(alpha: 0.5),
            minimumSize: Size(width ?? 0, height),
            padding: padding,
            shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
            elevation: 0,
          ),
          child: child,
        );
        break;

      case AppButtonVariant.text:
        buttonWidget = TextButton(
          onPressed: isLoading ? null : onPressed,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.earthBrown,
            minimumSize: Size(width ?? 0, height),
            padding: padding,
          ),
          child: child,
        );
        break;
    }

    if (width != null) {
      return SizedBox(width: width, child: buttonWidget);
    }
    return buttonWidget;
  }

  Color _getTextColor() {
    switch (variant) {
      case AppButtonVariant.primary:
      case AppButtonVariant.danger:
        return Colors.white;
      case AppButtonVariant.secondary:
      case AppButtonVariant.outline:
        return AppColors.deepCharcoal;
      case AppButtonVariant.text:
        return AppColors.earthBrown;
    }
  }
}
