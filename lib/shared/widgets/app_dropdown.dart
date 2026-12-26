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
    this.height = 42,
    this.prefixIcon,
    this.isExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveHint = hintWidget ??
        (hint != null
            ? Text(
                hint!,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                ),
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
        style: AppTypography.bodySmall.copyWith(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w500,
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
