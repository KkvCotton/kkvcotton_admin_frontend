import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class CustomerAuthShell extends StatelessWidget {
  final String heroAsset;
  final String heroEyebrow;
  final String heroTitle;
  final String heroSubtitle;
  final String backLabel;
  final VoidCallback onBack;
  final String topRightLabel;
  final String title;
  final Widget subtitleWidget;
  final String? errorMessage;
  final Widget formContent;

  const CustomerAuthShell({
    super.key,
    required this.heroAsset,
    required this.heroEyebrow,
    required this.heroTitle,
    required this.heroSubtitle,
    required this.backLabel,
    required this.onBack,
    required this.topRightLabel,
    required this.title,
    required this.subtitleWidget,
    this.errorMessage,
    required this.formContent,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isCompact = screenWidth < 780;

    return Scaffold(
      backgroundColor: AppColors.cottonWhite,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? AppSpacing.md : AppSpacing.xl,
              vertical: AppSpacing.xl,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 940),
              child: Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppSpacing.roundedXl,
                  border: Border.all(color: AppColors.borderSubtle),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.deepCharcoal.withValues(alpha: 0.06),
                      blurRadius: 24,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: isCompact
                    ? Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SizedBox(
                            height: 220,
                            child: _HeroPanel(
                              heroAsset: heroAsset,
                              heroEyebrow: heroEyebrow,
                              heroTitle: heroTitle,
                              heroSubtitle: heroSubtitle,
                              compact: true,
                            ),
                          ),
                          _FormPanel(
                            backLabel: backLabel,
                            onBack: onBack,
                            topRightLabel: topRightLabel,
                            title: title,
                            subtitleWidget: subtitleWidget,
                            errorMessage: errorMessage,
                            formContent: formContent,
                            compact: true,
                          ),
                        ],
                      )
                    : IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              flex: 48,
                              child: _HeroPanel(
                                heroAsset: heroAsset,
                                heroEyebrow: heroEyebrow,
                                heroTitle: heroTitle,
                                heroSubtitle: heroSubtitle,
                                compact: false,
                              ),
                            ),
                            Expanded(
                              flex: 52,
                              child: _FormPanel(
                                backLabel: backLabel,
                                onBack: onBack,
                                topRightLabel: topRightLabel,
                                title: title,
                                subtitleWidget: subtitleWidget,
                                errorMessage: errorMessage,
                                formContent: formContent,
                                compact: false,
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeroPanel extends StatelessWidget {
  final String heroAsset;
  final String heroEyebrow;
  final String heroTitle;
  final String heroSubtitle;
  final bool compact;

  const _HeroPanel({
    required this.heroAsset,
    required this.heroEyebrow,
    required this.heroTitle,
    required this.heroSubtitle,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.asset(
          heroAsset,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Container(
            color: AppColors.earthBrownDark,
          ),
        ),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                AppColors.deepCharcoal.withValues(alpha: 0.35),
                AppColors.deepCharcoal.withValues(alpha: 0.55),
                AppColors.deepCharcoal.withValues(alpha: 0.88),
              ],
              stops: const [0.0, 0.45, 1.0],
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.all(compact ? AppSpacing.lg : AppSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: AppSpacing.roundedMd,
                    ),
                    child: const Icon(
                      Icons.spa_outlined,
                      size: 18,
                      color: AppColors.earthBrownDark,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Text(
                    'KKV Cotton',
                    style: AppTypography.headlineSmall.copyWith(
                      color: AppColors.cottonWhite,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    heroEyebrow,
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.warmCream.withValues(alpha: 0.9),
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    heroTitle,
                    style: (compact
                            ? AppTypography.headlineSmall
                            : AppTypography.displaySmall)
                        .copyWith(
                      color: AppColors.cottonWhite,
                      fontWeight: FontWeight.w700,
                      height: 1.25,
                    ),
                  ),
                  if (!compact) ...[
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      heroSubtitle,
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.warmCream.withValues(alpha: 0.9),
                        height: 1.45,
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _FormPanel extends StatelessWidget {
  final String backLabel;
  final VoidCallback onBack;
  final String topRightLabel;
  final String title;
  final Widget subtitleWidget;
  final String? errorMessage;
  final Widget formContent;
  final bool compact;

  const _FormPanel({
    required this.backLabel,
    required this.onBack,
    required this.topRightLabel,
    required this.title,
    required this.subtitleWidget,
    this.errorMessage,
    required this.formContent,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? AppSpacing.lg : AppSpacing.xxl,
        vertical: compact ? AppSpacing.lg : AppSpacing.xl,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              InkWell(
                onTap: onBack,
                borderRadius: AppSpacing.roundedSm,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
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
                        backLabel,
                        style: AppTypography.labelMedium.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Text(
                topRightLabel,
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            title,
            style: AppTypography.displaySmall.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          subtitleWidget,
          const SizedBox(height: AppSpacing.lg),
          if (errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: AppSpacing.sm,
              ),
              decoration: BoxDecoration(
                color: AppColors.errorLight,
                borderRadius: AppSpacing.roundedMd,
                border: Border.all(color: AppColors.errorBorder),
              ),
              child: Text(
                errorMessage!,
                style: AppTypography.bodySmall.copyWith(color: AppColors.error),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          formContent,
        ],
      ),
    );
  }
}

class CustomerAuthCheckboxRow extends StatelessWidget {
  final bool value;
  final ValueChanged<bool> onChanged;
  final Widget label;

  const CustomerAuthCheckboxRow({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!value),
      borderRadius: AppSpacing.roundedSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? AppColors.earthBrownDark : AppColors.surface,
                border: Border.all(
                  color: value ? AppColors.earthBrownDark : AppColors.border,
                  width: 1.5,
                ),
              ),
              child: value
                  ? const Icon(
                      Icons.check,
                      size: 12,
                      color: AppColors.cottonWhite,
                    )
                  : null,
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(child: label),
          ],
        ),
      ),
    );
  }
}

class CustomerAuthFooterPrompt extends StatelessWidget {
  final String prompt;
  final String actionText;
  final VoidCallback onTap;

  const CustomerAuthFooterPrompt({
    super.key,
    required this.prompt,
    required this.actionText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SizedBox(height: AppSpacing.lg),
        const Divider(color: AppColors.divider),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              prompt,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              onTap: onTap,
              borderRadius: AppSpacing.roundedSm,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                child: Text(
                  actionText,
                  style: AppTypography.labelLarge.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
