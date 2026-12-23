import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

enum DeleteProductAction { archive, delete }

class DeleteProductDialog extends StatefulWidget {
  final String productName;
  final String sku;
  final String? categoryName;
  final String primaryImageUrl;
  final Future<ProductDependenciesModel> Function() fetchDependencies;

  const DeleteProductDialog({
    super.key,
    required this.productName,
    required this.sku,
    this.categoryName,
    required this.primaryImageUrl,
    required this.fetchDependencies,
  });

  static Future<DeleteProductAction?> show(
    BuildContext context, {
    required String productName,
    required String sku,
    String? categoryName,
    required String primaryImageUrl,
    required Future<ProductDependenciesModel> Function() fetchDependencies,
  }) {
    return showDialog<DeleteProductAction>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => DeleteProductDialog(
        productName: productName,
        sku: sku,
        categoryName: categoryName,
        primaryImageUrl: primaryImageUrl,
        fetchDependencies: fetchDependencies,
      ),
    );
  }

  @override
  State<DeleteProductDialog> createState() => _DeleteProductDialogState();
}

class _DeleteProductDialogState extends State<DeleteProductDialog> {
  bool _isChecking = true;
  ProductDependenciesModel? _dependencies;
  bool _checkFailed = false;

  @override
  void initState() {
    super.initState();
    _loadDependencies();
  }

  Future<void> _loadDependencies() async {
    try {
      final result = await widget.fetchDependencies();
      if (mounted) {
        setState(() {
          _dependencies = result;
          _isChecking = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _checkFailed = true;
          _isChecking = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool canDelete =
        !_isChecking && (_dependencies?.eligibleForPermanentDelete ?? false);

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.errorLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      size: 20,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Delete Product Permanently?',
                          style: AppTypography.titleLarge.copyWith(
                            fontWeight: FontWeight.w700,
                            color: AppColors.deepCharcoal,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Action requires explicit confirmation',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    icon: const Icon(
                      Icons.close,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 28,
                      minHeight: 28,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),

              // Product Summary Box
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.warmCream.withValues(alpha: 0.7),
                  borderRadius: AppSpacing.roundedLg,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    ClipRRect(
                      borderRadius: AppSpacing.roundedMd,
                      child: Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: AppSpacing.roundedMd,
                          border: Border.all(color: AppColors.borderSubtle),
                        ),
                        child: widget.primaryImageUrl.isNotEmpty
                            ? Image.network(
                                widget.primaryImageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) => const Icon(
                                  Icons.inventory_2_outlined,
                                  size: 20,
                                  color: AppColors.textTertiary,
                                ),
                              )
                            : const Icon(
                                Icons.inventory_2_outlined,
                                size: 20,
                                color: AppColors.earthBrown,
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.productName,
                            style: AppTypography.titleSmall.copyWith(
                              fontWeight: FontWeight.w700,
                              color: AppColors.deepCharcoal,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            'SKU: ${widget.sku}${widget.categoryName != null && widget.categoryName!.isNotEmpty ? ' • Category: ${widget.categoryName}' : ''}',
                            style: AppTypography.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Order Dependencies Card
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Order Dependencies',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    _buildDependencyBadge(),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Warning Copy
              RichText(
                text: TextSpan(
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                  children: [
                    const TextSpan(
                      text:
                          'Deleting removes this SKU, its pricing rules, and gallery images from the catalog. If you want to preserve historical analytics, choose ',
                    ),
                    TextSpan(
                      text: 'Archive Product',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const TextSpan(text: ' instead.'),
                  ],
                ),
              ),

              const SizedBox(height: 18),
              const Divider(height: 1, color: AppColors.borderSubtle),
              const SizedBox(height: 16),

              // Footer Actions
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: () =>
                        Navigator.of(context).pop(DeleteProductAction.archive),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.deepCharcoal,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      textStyle: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.deepCharcoal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                    child: const Text('Archive Instead'),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(null),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.surface,
                          foregroundColor: AppColors.deepCharcoal,
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          textStyle: AppTypography.labelMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.deepCharcoal,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppSpacing.roundedMd,
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: canDelete
                            ? () => Navigator.of(context)
                                .pop(DeleteProductAction.delete)
                            : null,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.error,
                          disabledBackgroundColor:
                              AppColors.error.withValues(alpha: 0.4),
                          foregroundColor: Colors.white,
                          disabledForegroundColor:
                              Colors.white.withValues(alpha: 0.85),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 11,
                          ),
                          textStyle: AppTypography.labelMedium.copyWith(
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppSpacing.roundedMd,
                          ),
                        ),
                        child: const Text('Confirm Delete'),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDependencyBadge() {
    if (_isChecking) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.warmCream,
          borderRadius: AppSpacing.roundedFull,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 11,
              height: 11,
              child: CircularProgressIndicator(
                strokeWidth: 1.8,
                color: AppColors.earthBrown,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              'Checking...',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      );
    }

    if (_checkFailed || _dependencies == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.warningLight,
          borderRadius: AppSpacing.roundedFull,
        ),
        child: Text(
          'Unavailable • Archive Recommended',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.warning,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    final deps = _dependencies!;
    if (deps.eligibleForPermanentDelete) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: AppColors.successLight,
          borderRadius: AppSpacing.roundedFull,
        ),
        child: Text(
          '${deps.pendingOrders} Pending Orders • Eligible',
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.success,
            fontWeight: FontWeight.w600,
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: AppSpacing.roundedFull,
      ),
      child: Text(
        '${deps.totalOrders} Historical Order${deps.totalOrders == 1 ? '' : 's'} • Blocked',
        style: AppTypography.labelSmall.copyWith(
          color: AppColors.error,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
