import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/data/models/category_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/providers/category_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/providers/product_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'delete_product_dialog.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class ProductFormView extends ConsumerStatefulWidget {
  final int? productId;

  const ProductFormView({super.key, this.productId});

  @override
  ConsumerState<ProductFormView> createState() => _ProductFormViewState();
}

class _ProductFormViewState extends ConsumerState<ProductFormView> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _skuController = TextEditingController();
  final _slugController = TextEditingController();
  final _shortDescController = TextEditingController();
  final _fullDescController = TextEditingController();
  final _priceController = TextEditingController();
  final _discountPriceController = TextEditingController();
  final _stockController = TextEditingController(text: '0');
  final _lowStockThresholdController = TextEditingController(text: '5');
  final _materialController = TextEditingController();
  final _fabricInfoController = TextEditingController();
  final _weightController = TextEditingController();
  final _sizesController = TextEditingController();
  final _coloursController = TextEditingController();
  final _manualImageUrlController = TextEditingController();

  final List<String> _imageUrls = [];
  int _primaryImageIndex = 0;

  String? _loadedCategoryName;
  ProductModel? _savedRecord;
  DateTime? _savedAt;
  int? _selectedCategoryId;
  String _status = 'ACTIVE';
  bool _isFeatured = false;
  bool _isNewArrival = false;

  bool _isLoadingInitial = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;
  bool _isArchiving = false;
  bool _isDeleting = false;
  bool _showUrlInput = false;

  @override
  void initState() {
    super.initState();
    if (widget.productId != null) {
      _loadProductData();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _skuController.dispose();
    _slugController.dispose();
    _shortDescController.dispose();
    _fullDescController.dispose();
    _priceController.dispose();
    _discountPriceController.dispose();
    _stockController.dispose();
    _lowStockThresholdController.dispose();
    _materialController.dispose();
    _fabricInfoController.dispose();
    _weightController.dispose();
    _sizesController.dispose();
    _coloursController.dispose();
    _manualImageUrlController.dispose();
    super.dispose();
  }

  Future<void> _loadProductData() async {
    setState(() => _isLoadingInitial = true);
    try {
      final repo = ref.read(productRepositoryProvider);
      final prod = await repo.getProductById(widget.productId!);
      _nameController.text = prod.name;
      _skuController.text = prod.sku;
      _slugController.text = prod.slug;
      _shortDescController.text = prod.shortDescription ?? '';
      _fullDescController.text = prod.fullDescription ?? '';
      _priceController.text = _formatNumberText(prod.price);
      _discountPriceController.text = prod.discountPrice != null
          ? _formatNumberText(prod.discountPrice!)
          : '';
      _stockController.text = prod.stockQuantity.toString();
      _lowStockThresholdController.text = prod.lowStockThreshold.toString();
      _materialController.text = prod.material ?? '';
      _fabricInfoController.text = prod.fabricInfo ?? '';
      _weightController.text = prod.weightGrams != null
          ? _formatNumberText(prod.weightGrams!)
          : '';
      _sizesController.text = prod.availableSizes ?? '';
      _coloursController.text = prod.availableColours ?? '';
      _selectedCategoryId = prod.categoryId;
      _loadedCategoryName = prod.categoryName;
      _status = prod.status;
      _isFeatured = prod.featured;
      _isNewArrival = prod.newArrival;

      _imageUrls.clear();
      _primaryImageIndex = 0;
      if (prod.images.isNotEmpty) {
        for (int i = 0; i < prod.images.length; i++) {
          _imageUrls.add(prod.images[i].imageUrl);
          if (prod.images[i].primary) {
            _primaryImageIndex = i;
          }
        }
      } else if (prod.primaryImageUrl.isNotEmpty) {
        _imageUrls.add(prod.primaryImageUrl);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load product: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingInitial = false);
    }
  }

  String _formatNumberText(double value) {
    if ((value - value.roundToDouble()).abs() < 0.001) {
      return value.round().toString();
    }
    return value.toString();
  }

  void _onNameChanged(String val) {
    if (widget.productId == null) {
      final slug = val
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s-]'), '')
          .trim()
          .replaceAll(RegExp(r'\s+'), '-');
      _slugController.text = slug;

      if (_skuController.text.isEmpty && val.trim().isNotEmpty) {
        final words = val.trim().split(RegExp(r'\s+'));
        final prefix = words
            .take(2)
            .map(
              (w) => w.substring(0, w.length >= 3 ? 3 : w.length).toUpperCase(),
            )
            .join('-');
        _skuController.text =
            'KKV-$prefix-${DateTime.now().millisecondsSinceEpoch % 1000}';
      }
    }
  }

  Future<void> _pickAndUploadImages() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      allowMultiple: true,
      withData: true,
    );

    if (result == null || result.files.isEmpty) return;

    setState(() => _isUploadingImage = true);
    try {
      final repo = ref.read(productRepositoryProvider);
      for (final file in result.files) {
        if (file.bytes == null) continue;
        if (file.size > 5 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('${file.name} exceeds the 5 MB size limit.'),
                backgroundColor: AppColors.warning,
              ),
            );
          }
          continue;
        }
        final url = await repo.uploadProductImage(file.bytes!, file.name);
        if (url.isNotEmpty && mounted) {
          setState(() {
            _imageUrls.add(url);
            if (_imageUrls.length == 1) _primaryImageIndex = 0;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Upload failed: $e. You can also paste an image URL below.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingImage = false);
    }
  }

  void _addManualImageUrl() {
    final url = _manualImageUrlController.text.trim();
    if (url.isEmpty) return;
    setState(() {
      _imageUrls.add(url);
      if (_imageUrls.length == 1) _primaryImageIndex = 0;
      _manualImageUrlController.clear();
      _showUrlInput = false;
    });
  }

  void _removeImageAt(int index) {
    setState(() {
      _imageUrls.removeAt(index);
      if (_imageUrls.isEmpty) {
        _primaryImageIndex = 0;
      } else if (_primaryImageIndex >= _imageUrls.length) {
        _primaryImageIndex = 0;
      } else if (index < _primaryImageIndex) {
        _primaryImageIndex--;
      }
    });
  }

  Future<void> _handleSave({String? overrideStatus}) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a product category')),
      );
      return;
    }

    final price = double.tryParse(_priceController.text.trim()) ?? 0.0;
    final discountText = _discountPriceController.text.trim();
    final discountPrice =
        discountText.isNotEmpty ? double.tryParse(discountText) : null;

    if (discountPrice != null && discountPrice >= price) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Discount price must be less than regular price.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(productRepositoryProvider);
      final stock = int.tryParse(_stockController.text.trim()) ?? 0;
      final lowStock =
          int.tryParse(_lowStockThresholdController.text.trim()) ?? 5;
      final cleanedWeight =
          _weightController.text.trim().replaceAll(RegExp(r'[^0-9.]'), '');
      final weight =
          cleanedWeight.isNotEmpty ? double.tryParse(cleanedWeight) : null;
      final effectiveStatus = overrideStatus ?? _status;

      final images = <Map<String, dynamic>>[
        for (int i = 0; i < _imageUrls.length; i++)
          {
            'imageUrl': _imageUrls[i],
            'primaryImage': i == _primaryImageIndex,
            'displayOrder': i,
          },
      ];

      final data = <String, dynamic>{
        'name': _nameController.text.trim(),
        'sku': _skuController.text.trim(),
        'slug': _slugController.text.trim(),
        'categoryId': _selectedCategoryId,
        'shortDescription': _shortDescController.text.trim().isNotEmpty
            ? _shortDescController.text.trim()
            : null,
        'fullDescription': _fullDescController.text.trim().isNotEmpty
            ? _fullDescController.text.trim()
            : null,
        'price': price,
        'discountPrice': discountPrice,
        'stockQuantity': stock,
        'lowStockThreshold': lowStock,
        'status': effectiveStatus,
        'featured': _isFeatured,
        'newArrival': _isNewArrival,
        'material': _materialController.text.trim().isNotEmpty
            ? _materialController.text.trim()
            : null,
        'fabricInfo': _fabricInfoController.text.trim().isNotEmpty
            ? _fabricInfoController.text.trim()
            : null,
        'weightGrams': weight,
        'availableSizes': _sizesController.text.trim().isNotEmpty
            ? _sizesController.text.trim()
            : null,
        'availableColours': _coloursController.text.trim().isNotEmpty
            ? _coloursController.text.trim()
            : null,
        'images': images,
      };

      final ProductModel saved;
      if (widget.productId != null) {
        saved = await repo.updateProduct(widget.productId!, data);
      } else {
        saved = await repo.createProduct(data);
      }

      ref.invalidate(productsListProvider);
      if (mounted) {
        setState(() {
          _savedRecord = saved;
          _savedAt = DateTime.now();
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(e.toString()),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleArchiveOrRestore() async {
    if (widget.productId == null || _isArchiving) return;
    final isCurrentlyArchived = _status.toUpperCase() == 'ARCHIVED';
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: isCurrentlyArchived ? 'Restore Product' : 'Archive Product',
      message: isCurrentlyArchived
          ? 'Restore "${_nameController.text.trim()}" to Active status?'
          : 'Archive "${_nameController.text.trim()}"? Historical order records will remain preserved.',
      confirmLabel: isCurrentlyArchived ? 'Restore' : 'Archive',
      isDestructive: !isCurrentlyArchived,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isArchiving = true);
    try {
      final repo = ref.read(productRepositoryProvider);
      if (isCurrentlyArchived) {
        await repo.updateBulkStatus([widget.productId!], 'ACTIVE');
        if (mounted) {
          setState(() => _status = 'ACTIVE');
        }
      } else {
        await repo.deleteProduct(widget.productId!);
      }
      ref.invalidate(productsListProvider);
      if (mounted) context.go('/admin/products');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(e.toString()),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isArchiving = false);
    }
  }

  Future<void> _handlePermanentDelete() async {
    if (widget.productId == null || _isDeleting) return;
    final action = await DeleteProductDialog.show(
      context,
      productName: _nameController.text.trim(),
      sku: _skuController.text.trim(),
      categoryName: _loadedCategoryName,
      primaryImageUrl: _imageUrls.isNotEmpty ? _imageUrls[_primaryImageIndex] : '',
      fetchDependencies: () => ref
          .read(productRepositoryProvider)
          .getProductDependencies(widget.productId!),
    );
    if (action == null || !mounted) return;

    if (action == DeleteProductAction.archive) {
      setState(() => _isArchiving = true);
      try {
        await ref.read(productRepositoryProvider).deleteProduct(widget.productId!);
        ref.invalidate(productsListProvider);
        if (mounted) context.go('/admin/products');
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(backgroundColor: AppColors.error, content: Text(e.toString())),
          );
        }
      } finally {
        if (mounted) setState(() => _isArchiving = false);
      }
      return;
    }

    setState(() => _isDeleting = true);
    try {
      await ref
          .read(productRepositoryProvider)
          .permanentlyDeleteProduct(widget.productId!);
      ref.invalidate(productsListProvider);
      if (mounted) context.go('/admin/products');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text(e.toString()),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  void _resetForNewProduct() {
    _nameController.clear();
    _skuController.clear();
    _slugController.clear();
    _shortDescController.clear();
    _fullDescController.clear();
    _priceController.clear();
    _discountPriceController.clear();
    _stockController.text = '0';
    _lowStockThresholdController.text = '5';
    _materialController.clear();
    _fabricInfoController.clear();
    _weightController.clear();
    _sizesController.clear();
    _coloursController.clear();
    _manualImageUrlController.clear();
    setState(() {
      _savedRecord = null;
      _savedAt = null;
      _imageUrls.clear();
      _primaryImageIndex = 0;
      _selectedCategoryId = null;
      _status = 'ACTIVE';
      _isFeatured = false;
      _isNewArrival = false;
      _showUrlInput = false;
    });
    if (widget.productId != null) {
      context.go('/admin/products/new');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final categoriesAsync = ref.watch(allCategoriesDropdownProvider);
    final isEdit = widget.productId != null;

    return AdminLayout(
      title: isEdit ? 'Edit Product' : 'Add New Product',
      subtitle: isEdit
          ? 'Update catalog details, pricing, media, or archive/delete this SKU.'
          : 'Create a cotton textile SKU with fabric specifications, pricing, variants, and multi-image gallery.',
      breadcrumbs: [
        'KKV Cotton',
        'Catalog',
        'Products',
        isEdit ? 'Edit' : 'New',
      ],
      backLabel: 'Back to Products',
      onBack: () => context.go('/admin/products'),
      primaryAction: _savedRecord != null
          ? null
          : (isEdit
                ? _buildHeaderStatusPill()
                : OutlinedButton(
                    onPressed: _isSaving
                        ? null
                        : () => _handleSave(overrideStatus: 'DRAFT'),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.deepCharcoal,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                      textStyle: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.deepCharcoal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                    child: const Text('Save Draft'),
                  )),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: _isLoadingInitial
          ? const LoadingIndicator(message: 'Loading product details...')
          : (_savedRecord != null
                ? _buildSavedConfirmationCard(_savedRecord!)
                : Form(
              key: _formKey,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isTwoCol = constraints.maxWidth >= 900;

                  final leftColumn = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildBasicInfoCard(isTwoCol),
                      const SizedBox(height: AppSpacing.md),
                      _buildImagesCard(isEdit),
                      const SizedBox(height: AppSpacing.md),
                      _buildTextileDetailsCard(isTwoCol, isEdit),
                    ],
                  );

                  final rightColumn = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (!isEdit) ...[
                        _buildOrganizationCard(categoriesAsync),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      _buildPricingInventoryCard(isEdit),
                      const SizedBox(height: AppSpacing.md),
                      _buildSubmitActions(isEdit),
                      if (isEdit) ...[
                        const SizedBox(height: AppSpacing.md),
                        _buildDangerZoneCard(),
                      ],
                    ],
                  );

                  if (isTwoCol) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 2, child: leftColumn),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(flex: 1, child: rightColumn),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      leftColumn,
                      const SizedBox(height: AppSpacing.md),
                      rightColumn,
                    ],
                  );
                },
              ),
            )),
    );
  }

  Widget _buildSavedConfirmationCard(ProductModel saved) {
    final syncedTime = (_savedAt ?? DateTime.now()).toLocal();
    final formattedTime =
        '${DateFormat('dd MMM yyyy, HH:mm').format(syncedTime)} ${syncedTime.timeZoneName}';

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 540),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: AppSpacing.roundedXl,
            border: Border.all(color: AppColors.borderSubtle),
            boxShadow: AppSpacing.cardShadow,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: const BoxDecoration(
                  color: AppColors.successLight,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.check_circle,
                  size: 30,
                  color: AppColors.successDark,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Catalog Record Saved',
                style: AppTypography.headlineSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Your changes have been persisted to the PostgreSQL database\nand synced with the live KKV Cotton storefront.',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 22),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.warmCream.withValues(alpha: 0.7),
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  children: [
                    _SavedDetailRow(label: 'Record', value: saved.name),
                    const SizedBox(height: 10),
                    _SavedDetailRow(label: 'SKU / Reference', value: saved.sku),
                    const SizedBox(height: 10),
                    _SavedDetailRow(label: 'Synced At', value: formattedTime),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => context.go('/admin/products'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.earthBrownDark,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        textStyle: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppSpacing.roundedMd,
                        ),
                      ),
                      child: const Text('Back to Catalog'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _resetForNewProduct,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.deepCharcoal,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        textStyle: AppTypography.labelMedium.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.deepCharcoal,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppSpacing.roundedMd,
                        ),
                      ),
                      child: const Text('Add Another'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderStatusPill() {
    final normalized = _status.toUpperCase();
    final Color bgColor;
    final Color textColor;
    final String label;

    switch (normalized) {
      case 'ACTIVE':
        bgColor = AppColors.successLight;
        textColor = AppColors.success;
        label = 'Active';
        break;
      case 'DRAFT':
        bgColor = AppColors.warningLight;
        textColor = AppColors.warningDark;
        label = 'Draft';
        break;
      case 'OUT_OF_STOCK':
        bgColor = AppColors.errorLight;
        textColor = AppColors.error;
        label = 'Out of Stock';
        break;
      case 'ARCHIVED':
        bgColor = AppColors.surfaceVariant;
        textColor = AppColors.textSecondary;
        label = 'Archived';
        break;
      default:
        bgColor = AppColors.surfaceVariant;
        textColor = AppColors.textSecondary;
        label = 'Inactive';
    }

    return PopupMenuButton<String>(
      tooltip: 'Change product status',
      onSelected: (val) => setState(() => _status = val),
      itemBuilder: (_) => const [
        PopupMenuItem(value: 'ACTIVE', child: Text('Active')),
        PopupMenuItem(value: 'DRAFT', child: Text('Draft')),
        PopupMenuItem(value: 'INACTIVE', child: Text('Inactive')),
        PopupMenuItem(value: 'OUT_OF_STOCK', child: Text('Out of Stock')),
        PopupMenuItem(value: 'ARCHIVED', child: Text('Archived')),
      ],
      child: Container(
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
      ),
    );
  }

  Widget _buildBasicInfoCard(bool isTwoCol) {
    final nameField = _LabeledField(
      label: 'Product name',
      child: TextFormField(
        controller: _nameController,
        onChanged: _onNameChanged,
        validator: (v) =>
            FormValidators.required(v, 'Product name is required'),
        decoration: _fieldDecoration('e.g. Organic Mulmul Bedspread — Ivory'),
      ),
    );

    final skuField = _LabeledField(
      label: 'SKU',
      child: TextFormField(
        controller: _skuController,
        validator: (v) => FormValidators.required(v, 'SKU is required'),
        decoration: _fieldDecoration('e.g. KKV-MUL-105'),
      ),
    );

    final slugField = _LabeledField(
      label: 'URL Slug',
      child: TextFormField(
        controller: _slugController,
        validator: (v) => FormValidators.required(v, 'URL Slug is required'),
        decoration: _fieldDecoration('e.g. organic-mulmul-bedspread-ivory'),
      ),
    );

    final shortDescField = _LabeledField(
      label: 'Short description',
      child: TextFormField(
        controller: _shortDescController,
        decoration: _fieldDecoration(
          'Breathable double-layer organic cotton mulmul bedspread',
        ),
      ),
    );

    final fullDescField = _LabeledField(
      label: 'Full description',
      child: TextFormField(
        controller: _fullDescController,
        maxLines: 4,
        decoration: _fieldDecoration(
          'Describe weave quality, care instructions, and finishing details...',
        ),
      ),
    );

    return _SectionCard(
      title: 'Basic Information',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          nameField,
          const SizedBox(height: 16),
          if (isTwoCol)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: skuField),
                const SizedBox(width: 14),
                Expanded(child: slugField),
              ],
            )
          else ...[
            skuField,
            const SizedBox(height: 16),
            slugField,
          ],
          const SizedBox(height: 16),
          shortDescField,
          const SizedBox(height: 16),
          fullDescField,
        ],
      ),
    );
  }

  Widget _buildImagesCard(bool isEdit) {
    return _SectionCard(
      title: 'Product Images',
      trailing: isEdit
          ? null
          : Text(
              'Select primary thumbnail',
              style: AppTypography.caption.copyWith(color: AppColors.textTertiary),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (int i = 0; i < _imageUrls.length; i++)
                _ImageThumbnailTile(
                  imageUrl: _imageUrls[i],
                  isPrimary: i == _primaryImageIndex,
                  onSelectPrimary: () =>
                      setState(() => _primaryImageIndex = i),
                  onRemove: () => _removeImageAt(i),
                ),

              // Upload Dropzone Tile
              InkWell(
                onTap: _isUploadingImage ? null : _pickAndUploadImages,
                borderRadius: AppSpacing.roundedMd,
                child: Container(
                  width: 240,
                  height: 108,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream.withValues(alpha: 0.45),
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(
                      color: AppColors.border,
                      width: 1.2,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: _isUploadingImage
                        ? [
                            const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.earthBrown,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Uploading...',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ]
                        : [
                            const Icon(
                              Icons.cloud_upload_outlined,
                              size: 22,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              isEdit ? 'Add more photos' : 'Upload product photos',
                              style: AppTypography.labelMedium.copyWith(
                                color: AppColors.deepCharcoal,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (!isEdit) ...[
                              const SizedBox(height: 2),
                              Text(
                                'JPG, PNG or WebP up to 5 MB',
                                style: AppTypography.captionSmall.copyWith(
                                  color: AppColors.textTertiary,
                                ),
                              ),
                            ],
                          ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (!_showUrlInput)
            InkWell(
              onTap: () => setState(() => _showUrlInput = true),
              child: Text(
                '+ Add image by URL',
                style: AppTypography.captionBold.copyWith(
                  color: AppColors.earthBrown,
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _manualImageUrlController,
                    onFieldSubmitted: (_) => _addManualImageUrl(),
                    decoration: _fieldDecoration('https://... image URL'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: _addManualImageUrl,
                  child: const Text('Add'),
                ),
                const SizedBox(width: 4),
                IconButton(
                  icon: const Icon(Icons.close, size: 18),
                  onPressed: () => setState(() => _showUrlInput = false),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _buildTextileDetailsCard(bool isTwoCol, bool isEdit) {
    final materialField = _LabeledField(
      label: 'Material',
      child: TextFormField(
        controller: _materialController,
        decoration: _fieldDecoration('e.g. 100% Organic Cotton'),
      ),
    );

    final fabricField = _LabeledField(
      label: 'Fabric weave / count',
      child: TextFormField(
        controller: _fabricInfoController,
        decoration: _fieldDecoration('e.g. 400TC Percale / Mulmul'),
      ),
    );

    final weightField = _LabeledField(
      label: isEdit ? 'Weight' : 'Weight (GSM / g)',
      child: TextFormField(
        controller: _weightController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: _fieldDecoration(isEdit ? 'e.g. 180' : 'e.g. 180 GSM'),
      ),
    );

    final sizesField = _LabeledField(
      label: isEdit ? 'Sizes' : 'Available sizes',
      child: TextFormField(
        controller: _sizesController,
        decoration: _fieldDecoration('e.g. Single, Queen, King'),
      ),
    );

    final coloursField = _LabeledField(
      label: 'Colours',
      child: TextFormField(
        controller: _coloursController,
        decoration: _fieldDecoration(
          'e.g. Cotton White, Warm Cream, Earth Brown',
        ),
      ),
    );

    if (isEdit) {
      return _SectionCard(
        title: 'Textile & Fabric Details',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (isTwoCol)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: materialField),
                  const SizedBox(width: 14),
                  Expanded(child: weightField),
                ],
              )
            else ...[
              materialField,
              const SizedBox(height: 16),
              weightField,
            ],
            const SizedBox(height: 16),
            if (isTwoCol)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: sizesField),
                  const SizedBox(width: 14),
                  Expanded(child: coloursField),
                ],
              )
            else ...[
              sizesField,
              const SizedBox(height: 16),
              coloursField,
            ],
          ],
        ),
      );
    }

    return _SectionCard(
      title: 'Textile & Fabric Details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isTwoCol)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: materialField),
                const SizedBox(width: 14),
                Expanded(child: fabricField),
              ],
            )
          else ...[
            materialField,
            const SizedBox(height: 16),
            fabricField,
          ],
          const SizedBox(height: 16),
          if (isTwoCol)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: weightField),
                const SizedBox(width: 14),
                Expanded(child: sizesField),
              ],
            )
          else ...[
            weightField,
            const SizedBox(height: 16),
            sizesField,
          ],
          const SizedBox(height: 16),
          coloursField,
        ],
      ),
    );
  }

  Widget _buildOrganizationCard(AsyncValue<List<CategoryModel>> categoriesAsync) {
    return _SectionCard(
      title: 'Organization',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          categoriesAsync.when(
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 10),
              child: Text('Loading categories...'),
            ),
            error: (_, _) => const Text('Failed to load categories'),
            data: (cats) => AppFormDropdown<int>(
              label: 'Category',
              hint: 'Select category',
              value: cats.any((c) => c.id == _selectedCategoryId)
                  ? _selectedCategoryId
                  : null,
              validator: (val) =>
                  val == null ? 'Please select a category' : null,
              items: [
                for (final c in cats)
                  DropdownMenuItem<int>(
                    value: c.id,
                    child: Text(
                      c.name,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) => setState(() => _selectedCategoryId = val),
            ),
          ),
          const SizedBox(height: 16),
          AppFormDropdown<String>(
            label: 'Status',
            hint: 'Select status',
            value: _status,
            items: const [
              DropdownMenuItem(value: 'ACTIVE', child: Text('Active')),
              DropdownMenuItem(value: 'DRAFT', child: Text('Draft')),
              DropdownMenuItem(value: 'INACTIVE', child: Text('Inactive')),
              DropdownMenuItem(
                value: 'OUT_OF_STOCK',
                child: Text('Out of Stock'),
              ),
              DropdownMenuItem(value: 'ARCHIVED', child: Text('Archived')),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _status = val);
            },
          ),
          const SizedBox(height: 18),
          _CircularFlagOption(
            label: 'Featured product',
            selected: _isFeatured,
            onTap: () => setState(() => _isFeatured = !_isFeatured),
          ),
          const SizedBox(height: 12),
          _CircularFlagOption(
            label: 'New arrival',
            selected: _isNewArrival,
            onTap: () => setState(() => _isNewArrival = !_isNewArrival),
          ),
        ],
      ),
    );
  }

  Widget _buildPricingInventoryCard(bool isEdit) {
    return _SectionCard(
      title: 'Pricing & Inventory',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LabeledField(
            label: 'Price (₹)',
            child: TextFormField(
              controller: _priceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              validator: (v) => FormValidators.positiveNumber(v, 'Price'),
              decoration: _fieldDecoration('e.g. 2650'),
            ),
          ),
          const SizedBox(height: 16),
          _LabeledField(
            label: 'Discount price (₹)',
            child: TextFormField(
              controller: _discountPriceController,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true),
              decoration: _fieldDecoration('Optional discounted price'),
            ),
          ),
          const SizedBox(height: 16),
          if (isEdit)
            InkWell(
              onTap: () =>
                  context.go('/admin/products/${widget.productId}/restock'),
              borderRadius: AppSpacing.roundedMd,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warmCream.withValues(alpha: 0.75),
                  borderRadius: AppSpacing.roundedMd,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Backend stock',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${_stockController.text} units',
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            )
          else
            _LabeledField(
              label: 'Initial stock quantity',
              child: TextFormField(
                controller: _stockController,
                keyboardType: TextInputType.number,
                validator: FormValidators.positiveInteger,
                decoration: _fieldDecoration('0'),
              ),
            ),
          const SizedBox(height: 16),
          _LabeledField(
            label: 'Low-stock threshold',
            child: TextFormField(
              controller: _lowStockThresholdController,
              keyboardType: TextInputType.number,
              validator: FormValidators.positiveInteger,
              decoration: _fieldDecoration('5'),
            ),
          ),
          if (isEdit) ...[
            const SizedBox(height: 18),
            _CircularFlagOption(
              label: 'Featured product',
              selected: _isFeatured,
              onTap: () => setState(() => _isFeatured = !_isFeatured),
            ),
            const SizedBox(height: 12),
            _CircularFlagOption(
              label: 'New arrival',
              selected: _isNewArrival,
              onTap: () => setState(() => _isNewArrival = !_isNewArrival),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSubmitActions(bool isEdit) {
    final isCurrentlyArchived = _status.toUpperCase() == 'ARCHIVED';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: (_isSaving || _isArchiving || _isDeleting)
              ? null
              : () => _handleSave(),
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
          child: _isSaving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : Text(isEdit ? 'Save Changes' : 'Create Product'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: (_isSaving || _isArchiving || _isDeleting)
              ? null
              : (isEdit
                    ? _handleArchiveOrRestore
                    : () => context.go('/admin/products')),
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
          child: _isArchiving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.deepCharcoal,
                  ),
                )
              : Text(
                  isEdit
                      ? (isCurrentlyArchived
                            ? 'Restore Product'
                            : 'Archive Product')
                      : 'Cancel',
                ),
        ),
      ],
    );
  }

  Widget _buildDangerZoneCard() {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.errorBorder),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Danger Zone',
            style: AppTypography.titleMedium.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Permanently remove this SKU if it has no historical order dependencies.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: (_isSaving || _isArchiving || _isDeleting)
                ? null
                : _handlePermanentDelete,
            icon: _isDeleting
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.delete_outline, size: 17),
            label: Text(_isDeleting ? 'Deleting...' : 'Delete Product'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: AppTypography.labelLarge.copyWith(
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: AppSpacing.roundedMd,
              ),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration(String hint) {
    return AppInputDecorations.form(hint: hint);
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;

  const _SectionCard({
    required this.title,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }
}

class _LabeledField extends StatelessWidget {
  final String label;
  final Widget child;

  const _LabeledField({
    required this.label,
    required this.child,
  });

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

class _ImageThumbnailTile extends StatelessWidget {
  final String imageUrl;
  final bool isPrimary;
  final VoidCallback onSelectPrimary;
  final VoidCallback onRemove;

  const _ImageThumbnailTile({
    required this.imageUrl,
    required this.isPrimary,
    required this.onSelectPrimary,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onSelectPrimary,
      borderRadius: AppSpacing.roundedMd,
      child: Container(
        width: 112,
        height: 108,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppColors.warmCream,
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(
            color: isPrimary ? AppColors.earthBrownDark : AppColors.border,
            width: isPrimary ? 1.8 : 1.0,
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.network(
              imageUrl,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const Center(
                child: Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.textTertiary,
                ),
              ),
            ),
            if (isPrimary)
              Positioned(
                top: 6,
                left: 6,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.earthBrownDark,
                    borderRadius: AppSpacing.roundedFull,
                  ),
                  child: Text(
                    'Primary',
                    style: AppTypography.captionSmall.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            Positioned(
              top: 5,
              right: 5,
              child: InkWell(
                onTap: onRemove,
                borderRadius: AppSpacing.roundedFull,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.close,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SavedDetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _SavedDetailRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Text(
            value,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w600,
            ),
            textAlign: TextAlign.end,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }
}

class _CircularFlagOption extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CircularFlagOption({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedSm,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: selected ? AppColors.earthBrownDark : AppColors.surface,
                border: Border.all(
                  color:
                      selected ? AppColors.earthBrownDark : AppColors.border,
                  width: 1.4,
                ),
              ),
              child: selected
                  ? const Icon(Icons.check, size: 12, color: Colors.white)
                  : null,
            ),
            const SizedBox(width: 10),
            Text(
              label,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
