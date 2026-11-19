import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/core/exceptions/app_exception.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'app_button.dart';

class ErrorStateView extends StatelessWidget {
  final Object error;
  final VoidCallback? onRetry;
  final String? customTitle;

  const ErrorStateView({
    super.key,
    required this.error,
    this.onRetry,
    this.customTitle,
  });

  @override
  Widget build(BuildContext context) {
    final isNotImplemented = error is EndpointNotImplementedException;
    final isNetwork = error is NetworkException;
    final isUnauthorized = error is UnauthorizedException;

    final String title = customTitle ??
        (isNotImplemented
            ? 'Backend Dependency Required'
            : isNetwork
                ? 'Backend Service Unavailable'
                : isUnauthorized
                    ? 'Session Expired'
                    : 'Unable to Load Data');

    final String message = error is AppException
        ? (error as AppException).message
        : error.toString();

    final IconData icon = isNotImplemented
        ? Icons.code_rounded
        : isNetwork
            ? Icons.cloud_off_rounded
            : isUnauthorized
                ? Icons.lock_outline_rounded
                : Icons.error_outline_rounded;

    final Color accentColor = isNotImplemented
        ? AppColors.info
        : isNetwork
            ? AppColors.warning
            : AppColors.error;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(color: accentColor.withValues(alpha: 0.3), width: 1),
              ),
              child: Icon(icon, size: 32, color: accentColor),
            ),
            const SizedBox(height: AppSpacing.md),
            Text(
              title,
              style: AppTypography.headlineSmall.copyWith(color: AppColors.textPrimary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.xs),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Text(
                message,
                style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                textAlign: TextAlign.center,
              ),
            ),
            if (isNotImplemented) ...[
              const SizedBox(height: AppSpacing.sm),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: AppSpacing.roundedSm,
                  border: Border.all(color: AppColors.border, width: 1),
                ),
                child: Text(
                  'Waiting for backend API deployment. No mock records substituted.',
                  style: AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
                ),
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: AppSpacing.lg),
              AppButton(
                text: 'Retry Request',
                onPressed: onRetry,
                icon: Icons.refresh,
                variant: AppButtonVariant.secondary,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
