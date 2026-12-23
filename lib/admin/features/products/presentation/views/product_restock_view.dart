import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/dashboard/presentation/providers/dashboard_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/providers/product_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class ProductRestockView extends ConsumerStatefulWidget {
  final int productId;

  const ProductRestockView({super.key, required this.productId});

  @override
  ConsumerState<ProductRestockView> createState() => _ProductRestockViewState();
}

class _ProductRestockViewState extends ConsumerState<ProductRestockView> {
  final _formKey = GlobalKey<FormState>();

  final _quantityController = TextEditingController();
  final _lotController = TextEditingController();
  final _warehouseController = TextEditingController();
  final _auditNoteController = TextEditingController();

  String _restockReason = 'Scheduled Mill Replenishment';

  static const List<String> _restockReasons = [
    'Scheduled Mill Replenishment',
    'Emergency Low-Stock Restock',
    'Weaving Batch Completion',
    'Customer Return Restock',
    'Inventory Reconciliation',
  ];

  ProductModel? _product;
  bool _isLoading = true;
  Object? _loadError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _loadProduct();
  }

  @override
  void dispose() {
    _quantityController.dispose();
    _lotController.dispose();
    _warehouseController.dispose();
    _auditNoteController.dispose();
    super.dispose();
  }

  Future<void> _loadProduct() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      final prod = await ref
          .read(productRepositoryProvider)
          .getProductById(widget.productId);
      if (mounted) {
        setState(() {
          _product = prod;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loadError = e;
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _confirmRestock() async {
    if (!(_formKey.currentState?.validate() ?? false) || _product == null) {
      return;
    }

    final qty = int.tryParse(_quantityController.text.trim()) ?? 0;
    if (qty <= 0) return;

    final lot = _lotController.text.trim();
    final warehouse = _warehouseController.text.trim();
    final note = _auditNoteController.text.trim();

    final reasonParts = <String>[
      _restockReason,
      if (lot.isNotEmpty) 'Lot: $lot',
      if (warehouse.isNotEmpty) 'Source: $warehouse',
      if (note.isNotEmpty) note,
    ];

    setState(() => _isSubmitting = true);
    try {
      await ref.read(productRepositoryProvider).adjustInventory(
            _product!.id,
            quantityChange: qty,
            reason: reasonParts.join(' | '),
          );
      ref.invalidate(productsListProvider);
      ref.invalidate(dashboardMetricsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Restocked +$qty units for ${_product!.sku} (New stock: ${_product!.stockQuantity + qty})',
            ),
            backgroundColor: AppColors.deepCharcoal,
          ),
        );
        context.go('/admin/products');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Restock failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final prod = _product;

    return AdminLayout(
      title: 'Restock Product Inventory',
      subtitle:
          'Add verified mill stock to replenish low inventory and log the source batch reference.',
      breadcrumbs: [
        'Products',
        if (prod != null) 'SKU: ${prod.sku}' else 'Product #${widget.productId}',
        'Restock',
      ],
      backLabel: 'Back to Products',
      onBack: () => context.go('/admin/products'),
      topRightLabel: prod != null ? 'SKU: ${prod.sku}' : null,
      primaryAction: prod != null ? _buildStockStatusBadge(prod) : null,
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: _isLoading
          ? const LoadingIndicator(message: 'Loading product stock details...')
          : _loadError != null || prod == null
              ? ErrorStateView(
                  error: _loadError ?? 'Product not found',
                  onRetry: _loadProduct,
                )
              : _buildBody(context, prod),
    );
  }

  Widget _buildStockStatusBadge(ProductModel product) {
    final Color bgColor;
    final Color textColor;
    final String label;

    if (product.isOutOfStock) {
      bgColor = AppColors.errorLight;
      textColor = AppColors.error;
      label = 'Out of Stock • 0 Units Left';
    } else if (product.isLowStock) {
      bgColor = AppColors.warningLight;
      textColor = AppColors.warningDark;
      label = 'Low Stock • ${product.stockQuantity} Units Left';
    } else {
      bgColor = AppColors.successLight;
      textColor = AppColors.success;
      label = 'In Stock • ${product.stockQuantity} Units';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.roundedFull,
      ),
      child: Text(
        label,
        style: AppTypography.labelSmall.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context, ProductModel product) {
    final addedQty = int.tryParse(_quantityController.text.trim()) ?? 0;
    final afterRestock = product.stockQuantity + (addedQty > 0 ? addedQty : 0);

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Product Summary Banner
          _buildProductBannerCard(product, afterRestock),
          const SizedBox(height: AppSpacing.md),

          // Main 2-column content
          LayoutBuilder(
            builder: (context, constraints) {
              final isTwoCol = constraints.maxWidth >= 880;
              final detailsCard = _buildReplenishmentCard(isTwoCol);
              final rightPanel = _buildRightPanel(context);

              if (isTwoCol) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: detailsCard),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(flex: 1, child: rightPanel),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  detailsCard,
                  const SizedBox(height: AppSpacing.md),
                  rightPanel,
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildProductBannerCard(ProductModel product, int afterRestock) {
    final currentStockColor = product.isOutOfStock
        ? AppColors.error
        : (product.isLowStock
              ? AppColors.warningDark
              : AppColors.deepCharcoal);

    final productInfo = Row(
      children: [
        ClipRRect(
          borderRadius: AppSpacing.roundedMd,
          child: Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: product.primaryImageUrl.isNotEmpty
                ? Image.network(
                    product.primaryImageUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.inventory_2_outlined,
                      size: 24,
                      color: AppColors.textTertiary,
                    ),
                  )
                : const Icon(
                    Icons.inventory_2_outlined,
                    size: 24,
                    color: AppColors.earthBrown,
                  ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                product.name,
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 4),
              Text(
                'SKU: ${product.sku} • Reorder Threshold: ${product.lowStockThreshold} units',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );

    final stockSummary = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Current Stock',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${product.stockQuantity}',
              style: AppTypography.headlineMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: currentStockColor,
              ),
            ),
          ],
        ),
        const SizedBox(width: 28),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'After Restock',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '$afterRestock',
              style: AppTypography.headlineMedium.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.success,
              ),
            ),
          ],
        ),
      ],
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          if (constraints.maxWidth >= 600) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: productInfo),
                const SizedBox(width: 24),
                stockSummary,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              productInfo,
              const SizedBox(height: 16),
              const Divider(height: 1, color: AppColors.borderSubtle),
              const SizedBox(height: 14),
              stockSummary,
            ],
          );
        },
      ),
    );
  }

  Widget _buildReplenishmentCard(bool isTwoCol) {
    final quantityField = _LabeledField(
      label: 'Quantity to Add',
      child: TextFormField(
        controller: _quantityController,
        keyboardType: TextInputType.number,
        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
        onChanged: (_) => setState(() {}),
        validator: (value) {
          if (value == null || value.trim().isEmpty) {
            return 'Enter quantity to add';
          }
          final parsed = int.tryParse(value.trim());
          if (parsed == null || parsed <= 0) {
            return 'Enter a whole number greater than 0';
          }
          return null;
        },
        decoration: _fieldDecoration('e.g. 50'),
      ),
    );

    final lotField = _LabeledField(
      label: 'Linked Traceability Lot',
      child: TextFormField(
        controller: _lotController,
        decoration: _fieldDecoration('e.g. LOT-2026-CB01 (Optional)'),
      ),
    );

    final warehouseField = _LabeledField(
      label: 'Source Warehouse / Mill',
      child: TextFormField(
        controller: _warehouseController,
        decoration: _fieldDecoration('e.g. Coimbatore Central Mill'),
      ),
    );

    final reasonField = AppFormDropdown<String>(
      label: 'Restock Reason',
      hint: 'Select reason',
      value: _restockReason,
      items: [
        for (final r in _restockReasons)
          DropdownMenuItem<String>(
            value: r,
            child: Text(r, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (val) {
        if (val != null) setState(() => _restockReason = val);
      },
    );

    final auditNoteField = _LabeledField(
      label: 'Audit Note',
      child: TextFormField(
        controller: _auditNoteController,
        maxLines: 3,
        decoration: _fieldDecoration(
          'Enter batch QC inspection details, dispatch hub reference, or verification notes...',
        ),
      ),
    );

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Replenishment Details',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 18),
          if (isTwoCol)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: quantityField),
                const SizedBox(width: 14),
                Expanded(child: lotField),
              ],
            )
          else ...[
            quantityField,
            const SizedBox(height: 16),
            lotField,
          ],
          const SizedBox(height: 16),
          if (isTwoCol)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: warehouseField),
                const SizedBox(width: 14),
                Expanded(child: reasonField),
              ],
            )
          else ...[
            warehouseField,
            const SizedBox(height: 16),
            reasonField,
          ],
          const SizedBox(height: 16),
          auditNoteField,
        ],
      ),
    );
  }

  Widget _buildRightPanel(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: AppSpacing.roundedLg,
            border: Border.all(color: AppColors.borderSubtle),
            boxShadow: AppSpacing.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Inventory Sync',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Stock increments are recorded atomically in PostgreSQL and clear any active low-stock alerts.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ElevatedButton(
          onPressed: _isSubmitting ? null : _confirmRestock,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.earthBrownDark,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 15),
            textStyle: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: AppSpacing.roundedMd,
            ),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Confirm Restock'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _isSubmitting ? null : () => context.go('/admin/products'),
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.deepCharcoal,
            side: const BorderSide(color: AppColors.border),
            padding: const EdgeInsets.symmetric(vertical: 15),
            textStyle: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.deepCharcoal,
            ),
            shape: RoundedRectangleBorder(
              borderRadius: AppSpacing.roundedMd,
            ),
          ),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  InputDecoration _fieldDecoration(String hint) {
    return AppInputDecorations.form(hint: hint);
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;

  const _LabeledField({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
