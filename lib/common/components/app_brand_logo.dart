import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';

/// Displays the official KKV Cotton brand emblem derived from `kkv_logo.jpg`.
class AppBrandLogo extends StatelessWidget {
  final double size;
  final BorderRadius? borderRadius;
  final bool circular;
  final bool showBorder;

  const AppBrandLogo({
    super.key,
    this.size = 32,
    this.borderRadius,
    this.circular = false,
    this.showBorder = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveRadius = borderRadius ?? AppSpacing.roundedSm;
    final borderWidth = showBorder ? 1.0 : 0.0;
    final innerSize = (size - (borderWidth * 2)).clamp(1.0, size);

    final fallback = ColoredBox(
      color: AppColors.warmCream,
      child: Center(
        child: Text(
          'KKV',
          style: TextStyle(
            fontSize: (innerSize * 0.34).clamp(8.0, 22.0),
            fontWeight: FontWeight.w800,
            color: AppColors.earthBrownDark,
            letterSpacing: 0.4,
          ),
        ),
      ),
    );

    final image = Image.asset(
      'assets/images/kkv_logo_icon.png',
      width: innerSize,
      height: innerSize,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.high,
      errorBuilder: (_, _, _) => fallback,
    );

    if (circular) {
      return Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(borderWidth),
        decoration: BoxDecoration(
          color: showBorder ? AppColors.border : null,
          shape: BoxShape.circle,
        ),
        child: ClipOval(child: image),
      );
    }

    final innerRadius = BorderRadius.only(
      topLeft: Radius.circular(
        (effectiveRadius.topLeft.x - borderWidth).clamp(0, 999),
      ),
      topRight: Radius.circular(
        (effectiveRadius.topRight.x - borderWidth).clamp(0, 999),
      ),
      bottomLeft: Radius.circular(
        (effectiveRadius.bottomLeft.x - borderWidth).clamp(0, 999),
      ),
      bottomRight: Radius.circular(
        (effectiveRadius.bottomRight.x - borderWidth).clamp(0, 999),
      ),
    );

    return Container(
      width: size,
      height: size,
      padding: EdgeInsets.all(borderWidth),
      decoration: BoxDecoration(
        color: showBorder ? AppColors.border : null,
        borderRadius: effectiveRadius,
      ),
      child: ClipRRect(
        borderRadius: innerRadius,
        child: image,
      ),
    );
  }
}
