import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';

class StockAdjustmentDialog extends StatefulWidget {
  final ProductModel product;
  final Future<void> Function(int quantityChange, String reason) onAdjust;

  const StockAdjustmentDialog({
    super.key,
    required this.product,
    required this.onAdjust,
  });

  static Future<bool?> show(
    BuildContext context, {
    required ProductModel product,
    required Future<void> Function(int quantityChange, String reason) onAdjust,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => StockAdjustmentDialog(product: product, onAdjust: onAdjust),
    );
  }

  @override
  State<StockAdjustmentDialog> createState() => _StockAdjustmentDialogState();
}

class _StockAdjustmentDialogState extends State<StockAdjustmentDialog> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _reasonController = TextEditingController();
  bool _isAddition = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _quantityController.dispose();
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final rawQty = int.tryParse(_quantityController.text.trim()) ?? 0;
    final change = _isAddition ? rawQty : -rawQty;

    setState(() => _isLoading = true);
    try {
      await widget.onAdjust(change, _reasonController.text.trim());
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.error, content: Text('Stock adjustment failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedLg),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    decoration: BoxDecoration(
                      color: AppColors.warmCream,
                      borderRadius: AppSpacing.roundedSm,
                    ),
                    child: const Icon(Icons.inventory_2_outlined, color: AppColors.earthBrown, size: 22),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text('Adjust Stock: ${widget.product.sku}', style: AppTypography.headlineSmall),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                'Current Available Stock: ${widget.product.stockQuantity} units',
                style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: AppSpacing.md),

              Row(
                children: [
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('+ Restock (Add)')),
                      selected: _isAddition,
                      onSelected: (val) => setState(() => _isAddition = true),
                      selectedColor: AppColors.successLight,
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: _isAddition ? AppColors.success : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: ChoiceChip(
                      label: const Center(child: Text('- Write-Off (Deduct)')),
                      selected: !_isAddition,
                      onSelected: (val) => setState(() => _isAddition = false),
                      selectedColor: AppColors.errorLight,
                      labelStyle: AppTypography.labelMedium.copyWith(
                        color: !_isAddition ? AppColors.error : AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),

              AppTextField(
                label: 'Adjustment Units *',
                hint: 'e.g. 25',
                controller: _quantityController,
                keyboardType: TextInputType.number,
                validator: FormValidators.positiveInteger,
              ),
              const SizedBox(height: AppSpacing.md),

              AppTextField(
                label: 'Audit Reason *',
                hint: 'e.g. Supplier delivery PO-4082, Damaged in transit...',
                controller: _reasonController,
                maxLines: 2,
                validator: (v) => FormValidators.required(v, 'Mandatory audit reason is required'),
              ),
              const SizedBox(height: AppSpacing.lg),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  AppButton(
                    text: 'Cancel',
                    variant: AppButtonVariant.outline,
                    onPressed: () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  AppButton(
                    text: 'Record Adjustment',
                    isLoading: _isLoading,
                    onPressed: _handleSubmit,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);
  }
}
