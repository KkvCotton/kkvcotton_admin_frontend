import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class AppDropdown<T> extends StatelessWidget {
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final String? hint;
  final Widget? hintWidget;
  final double? width;
  final double height;
  final Widget? prefixIcon;
  final bool isExpanded;

  const AppDropdown({
    super.key,
    required this.value,
    required this.items,
    required this.onChanged,
    this.hint,
    this.hintWidget,
    this.width,
    this.height = 44,
    this.prefixIcon,
    this.isExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveHint = hintWidget ??
        (hint != null
            ? Text(
                hint!,
                style: AppTypography.searchSmall.copyWith(
                  color: AppColors.textTertiary,
                ),
                overflow: TextOverflow.ellipsis,
              )
            : null);

    Widget dropdownWidget = DropdownButtonHideUnderline(
      child: DropdownButton<T>(
        value: value,
        items: items,
        onChanged: onChanged,
        isDense: true,
        isExpanded: isExpanded,
        borderRadius: AppSpacing.roundedMd,
        dropdownColor: AppColors.surface,
        icon: const Icon(
          Icons.keyboard_arrow_down,
          size: 20,
          color: AppColors.textSecondary,
        ),
        style: AppTypography.searchSmall.copyWith(
          color: AppColors.textPrimary,
        ),
        hint: effectiveHint,
      ),
    );

    final Widget content = prefixIcon != null
        ? Row(
            mainAxisSize: isExpanded ? MainAxisSize.max : MainAxisSize.min,
            children: [
              prefixIcon!,
              const SizedBox(width: 8),
              isExpanded ? Expanded(child: dropdownWidget) : dropdownWidget,
            ],
          )
        : dropdownWidget;

    Widget container = Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: AppColors.border, width: 1),
      ),
      alignment: (width != null || isExpanded) ? Alignment.centerLeft : null,
      child: (width == null && !isExpanded)
          ? Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1.0,
              child: content,
            )
          : content,
    );

    if (width != null) {
      return SizedBox(width: width, child: container);
    }
    return container;
  }
}

class AppFormDropdown<T> extends StatelessWidget {
  final String? label;
  final String? hint;
  final T? value;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final FormFieldValidator<T>? validator;

  const AppFormDropdown({
    super.key,
    this.label,
    this.hint,
    required this.value,
    required this.items,
    required this.onChanged,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (label != null) ...[
          Text(
            label!,
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
        ],
        DropdownButtonFormField<T>(
          initialValue: value,
          isExpanded: true,
          isDense: true,
          dropdownColor: AppColors.surface,
          borderRadius: AppSpacing.roundedMd,
          validator: validator,
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textPrimary,
          ),
          icon: const Icon(
            Icons.keyboard_arrow_down,
            size: 20,
            color: AppColors.textSecondary,
          ),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: AppTypography.bodyMedium.copyWith(
              color: AppColors.textTertiary,
            ),
            filled: true,
            fillColor: AppColors.surface,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 12,
            ),
            border: OutlineInputBorder(
              borderRadius: AppSpacing.roundedMd,
              borderSide: const BorderSide(color: AppColors.border, width: 1),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppSpacing.roundedMd,
              borderSide: const BorderSide(color: AppColors.border, width: 1),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: AppSpacing.roundedMd,
              borderSide: const BorderSide(
                color: AppColors.earthBrown,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: AppSpacing.roundedMd,
              borderSide: const BorderSide(color: AppColors.error, width: 1),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: AppSpacing.roundedMd,
              borderSide: const BorderSide(color: AppColors.error, width: 1.5),
            ),
          ),
          items: items,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
