import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/core/utils/debouncer.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class AppSearchField extends StatefulWidget {
  final String hint;
  final ValueChanged<String> onSearch;
  final String? initialValue;
  final double? width;

  const AppSearchField({
    super.key,
    this.hint = 'Search by keyword, SKU, or name...',
    required this.onSearch,
    this.initialValue,
    this.width,
  });

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  late final TextEditingController _controller;
  late final Debouncer _debouncer;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialValue);
    _debouncer = Debouncer(delay: const Duration(milliseconds: 400));
  }

  @override
  void dispose() {
    _debouncer.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String query) {
    setState(() {});
    _debouncer.run(() {
      widget.onSearch(query.trim());
    });
  }

  void _onClear() {
    _controller.clear();
    setState(() {});
    widget.onSearch('');
  }

  @override
  Widget build(BuildContext context) {
    final searchInput = SizedBox(
      height: 42,
      child: TextField(
        controller: _controller,
        onChanged: _onChanged,
        style: AppTypography.searchSmall.copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          hintText: widget.hint,
          hintStyle: AppTypography.searchSmall.copyWith(
            color: AppColors.textTertiary,
          ),
          prefixIcon: const Icon(
            Icons.search,
            size: 20,
            color: AppColors.textSecondary,
          ),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close,
                    size: 18,
                    color: AppColors.textTertiary,
                  ),
                  onPressed: _onClear,
                )
              : null,
          filled: true,
          fillColor: AppColors.surface,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 8,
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
        ),
      ),
    );

    if (widget.width != null) {
      return SizedBox(width: widget.width, child: searchInput);
    }
    return searchInput;
  }
}
