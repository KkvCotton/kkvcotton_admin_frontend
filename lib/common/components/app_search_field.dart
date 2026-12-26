import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/core/utils/debouncer.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class AppSearchField extends StatefulWidget {
  final String hint;
  final ValueChanged<String> onSearch;
  final String? initialValue;
  final double? width;
  final double height;

  const AppSearchField({
    super.key,
    this.hint = 'Search by keyword, SKU, or name...',
    required this.onSearch,
    this.initialValue,
    this.width,
    this.height = 44,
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
      width: widget.width,
      height: widget.height,
      child: TextField(
        controller: _controller,
        onChanged: _onChanged,
        style: AppTypography.searchSmall.copyWith(color: AppColors.textPrimary),
        textAlignVertical: TextAlignVertical.center,
        decoration: AppInputDecorations.form(
          hint: widget.hint,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          prefixIcon: const Icon(
            Icons.search,
            size: 17,
            color: AppColors.textSecondary,
          ),
          suffixIcon: _controller.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(
                    Icons.close,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 32,
                    minHeight: 32,
                  ),
                  padding: EdgeInsets.zero,
                  onPressed: _onClear,
                )
              : null,
        ).copyWith(
          hintStyle: AppTypography.searchSmall.copyWith(
            color: AppColors.textTertiary,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 36,
            minHeight: 36,
          ),
          suffixIconConstraints: const BoxConstraints(
            minWidth: 34,
            minHeight: 34,
          ),
        ),
      ),
    );

    return searchInput;
  }
}
