import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class AppStatusBadge extends StatelessWidget {
  final String status;
  final bool? isActive;
  final double? fontSize;

  const AppStatusBadge({
    super.key,
    required this.status,
    this.isActive,
    this.fontSize,
  });

  factory AppStatusBadge.active(bool active) {
    return AppStatusBadge(
      status: active ? 'ACTIVE' : 'INACTIVE',
      isActive: active,
    );
  }

  @override
  Widget build(BuildContext context) {
    final style = _getStatusBadgeStyle(status.toUpperCase(), isActive);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: style.backgroundColor,
        borderRadius: AppSpacing.roundedFull,
        border: Border.all(color: style.borderColor, width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: style.textColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            _formatStatusLabel(status),
            style: AppTypography.labelSmall.copyWith(
              color: style.textColor,
              fontWeight: FontWeight.w600,
              fontSize: fontSize ?? 11,
            ),
          ),
        ],
      ),
    );
  }

  String _formatStatusLabel(String raw) {
    return raw.replaceAll('_', ' ').toLowerCase().split(' ').map((word) {
      if (word.isEmpty) return word;
      return word[0].toUpperCase() + word.substring(1);
    }).join(' ');
  }

  _BadgeStyle _getStatusBadgeStyle(String status, bool? active) {
    if (active != null) {
      if (active) {
        return _BadgeStyle(
          textColor: AppColors.success,
          backgroundColor: AppColors.successLight,
          borderColor: AppColors.successBorder,
        );
      } else {
        return _BadgeStyle(
          textColor: AppColors.textTertiary,
          backgroundColor: AppColors.surfaceVariant,
          borderColor: AppColors.border,
        );
      }
    }

    switch (status) {
      case 'ACTIVE':
      case 'CAPTURED':
      case 'DELIVERED':
      case 'CONFIRMED':
      case 'ACCEPTED':
      case 'SUCCESS':
        return _BadgeStyle(
          textColor: AppColors.success,
          backgroundColor: AppColors.successLight,
          borderColor: AppColors.successBorder,
        );

      case 'PENDING':
      case 'CREATED':
      case 'PROCESSING':
      case 'PACKED':
      case 'PICKUP_PENDING':
      case 'PICKED_UP':
      case 'IN_TRANSIT':
      case 'OUT_FOR_DELIVERY':
      case 'ASSIGNED':
      case 'AUTHORIZED':
      case 'PARTIALLY_REFUNDED':
        return _BadgeStyle(
          textColor: AppColors.warning,
          backgroundColor: AppColors.warningLight,
          borderColor: AppColors.warningBorder,
        );

      case 'SHIPPED':
      case 'REFUNDED':
      case 'RETURN_REQUESTED':
        return _BadgeStyle(
          textColor: AppColors.info,
          backgroundColor: AppColors.infoLight,
          borderColor: AppColors.infoBorder,
        );

      case 'INACTIVE':
      case 'CANCELLED':
      case 'FAILED':
      case 'RETURNED':
      case 'EXPIRED':
      case 'OUT_OF_STOCK':
        return _BadgeStyle(
          textColor: AppColors.error,
          backgroundColor: AppColors.errorLight,
          borderColor: AppColors.errorBorder,
        );

      default:
        return _BadgeStyle(
          textColor: AppColors.textSecondary,
          backgroundColor: AppColors.warmCream,
          borderColor: AppColors.naturalBeige,
        );
    }
  }
}

class _BadgeStyle {
  final Color textColor;
  final Color backgroundColor;
  final Color borderColor;

  const _BadgeStyle({
    required this.textColor,
    required this.backgroundColor,
    required this.borderColor,
  });
}
