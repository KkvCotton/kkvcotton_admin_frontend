import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/providers/category_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/presentation/providers/product_provider.dart';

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
  final _materialController = TextEditingController(
    text: '100% Pure Combed Cotton',
  );
  final _fabricInfoController = TextEditingController();
  final _weightController = TextEditingController();
  final _sizesController = TextEditingController();
  final _coloursController = TextEditingController();
  final _imageUrlController = TextEditingController();

  int? _selectedCategoryId;
  String _status = 'ACTIVE';
  bool _isFeatured = false;
  bool _isNewArrival = false;

  bool _isLoadingInitial = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;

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
    _imageUrlController.dispose();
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
      _priceController.text = prod.price.toString();
      _discountPriceController.text = prod.discountPrice?.toString() ?? '';
      _stockController.text = prod.stockQuantity.toString();
      _lowStockThresholdController.text = prod.lowStockThreshold.toString();
      _materialController.text = prod.material ?? '';
      _fabricInfoController.text = prod.fabricInfo ?? '';
      _weightController.text = prod.weightGrams?.toString() ?? '';
      _sizesController.text = prod.availableSizes ?? '';
      _coloursController.text = prod.availableColours ?? '';
      _selectedCategoryId = prod.categoryId;
      _status = prod.status;
      _isFeatured = prod.featured;
      _isNewArrival = prod.newArrival;
      _imageUrlController.text = prod.primaryImageUrl;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load product: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoadingInitial = false);
    }
  }

  void _onNameChanged(String val) {
    if (widget.productId == null) {
      final slug = val
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s-]'), '')
          .replaceAll(RegExp(r'\s+'), '-');
      _slugController.text = slug;

      if (_skuController.text.isEmpty && val.isNotEmpty) {
        final words = val.trim().split(RegExp(r'\s+'));
        final prefix = words
            .take(2)
            .map(
              (w) => w.substring(0, w.length >= 3 ? 3 : w.length).toUpperCase(),
            )
            .join('-');
        _skuController.text =
            'KKV-$prefix-${DateTime.now().millisecondsSinceEpoch % 10000}';
      }
    }
  }

  Future<void> _pickAndUploadImage() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );

    if (result != null && result.files.single.bytes != null) {
      final file = result.files.single;
      setState(() => _isUploadingImage = true);
      try {
        final repo = ref.read(productRepositoryProvider);
        final url = await repo.uploadProductImage(file.bytes!, file.name);
        _imageUrlController.text = url;
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'Upload failed: $e. You can also paste an image URL directly.',
              ),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isUploadingImage = false);
      }
    }
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a product category')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(productRepositoryProvider);
      final price = double.tryParse(_priceController.text) ?? 0.0;
      final discountPrice = double.tryParse(_discountPriceController.text);
      final stock = int.tryParse(_stockController.text) ?? 0;
      final lowStock = int.tryParse(_lowStockThresholdController.text) ?? 5;
      final weight = double.tryParse(_weightController.text);

      final images = <Map<String, dynamic>>[];
      if (_imageUrlController.text.trim().isNotEmpty) {
        images.add({
          'imageUrl': _imageUrlController.text.trim(),
          'isPrimary': true,
          'displayOrder': 0,
        });
      }

      final data = {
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
        'status': _status,
        'isFeatured': _isFeatured,
        'isNewArrival': _isNewArrival,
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

      if (widget.productId != null) {
        await repo.updateProduct(widget.productId!, data);
      } else {
        await repo.createProduct(data);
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
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final categoriesAsync = ref.watch(allCategoriesDropdownProvider);
    final isEdit = widget.productId != null;

    return AdminLayout(
      title: isEdit ? 'Edit Product' : 'Add New Textile Product',
      subtitle: 'Specify fabric parameters, SKU identifiers, pricing, and initial stock quantities',
      breadcrumbs: [
        'KKV Cotton',
        'Catalog',
        'Products',
        isEdit ? 'Edit' : 'New',
      ],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: _isLoadingInitial
          ? const LoadingIndicator(message: 'Loading product details...')
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Basic Identification
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Product Identification & Category',
                            style: AppTypography.headlineSmall,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: AppTextField(
                                  label: 'Product Name *',
                                  hint:
                                      'e.g. Coimbatore Soft Pure Cotton Saree',
                                  controller: _nameController,
                                  onChanged: _onNameChanged,
                                  validator: (v) => FormValidators.required(
                                    v,
                                    'Product name is required',
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                flex: 2,
                                child: AppTextField(
                                  label: 'Product SKU *',
                                  hint: 'KKV-SAR-001',
                                  controller: _skuController,
                                  validator: (v) => FormValidators.required(
                                    v,
                                    'SKU is required',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),

                          Row(
                            children: [
                              Expanded(
                                child: categoriesAsync.when(
                                  loading: () =>
                                      const Text('Loading categories...'),
                                  error: (_, _) =>
                                      const Text('Failed to load categories'),
                                  data: (cats) => Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Category *',
                                        style: AppTypography.labelMedium,
                                      ),
                                      const SizedBox(height: 6),
                                      DropdownButtonFormField<int>(
                                        initialValue: _selectedCategoryId,
                                        decoration: const InputDecoration(
                                          hintText: 'Select Category',
                                        ),
                                        items: [
                                          for (final c in cats)
                                            DropdownMenuItem(
                                              value: c.id,
                                              child: Text(c.name),
                                            ),
                                        ],
                                        onChanged: (val) => setState(
                                          () => _selectedCategoryId = val,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: AppTextField(
                                  label: 'URL Slug *',
                                  hint: 'coimbatore-soft-pure-cotton-saree',
                                  controller: _slugController,
                                  validator: (v) => FormValidators.required(
                                    v,
                                    'Slug is required',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),

                          AppTextField(
                            label: 'Short Description',
                            hint: '1-2 sentence highlight for catalog cards and search preview',
                            controller: _shortDescController,
                            maxLines: 2,
                          ),
                          const SizedBox(height: AppSpacing.md),

                          AppTextField(
                            label: 'Full Description',
                            hint: 'Detailed product details including weaving technique, pallu, and washing instructions',
                            controller: _fullDescController,
                            maxLines: 4,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Pricing & Authoritative Inventory
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Pricing & Inventory Stock',
                            style: AppTypography.headlineSmall,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          Row(
                            children: [
                              Expanded(
                                child: AppTextField(
                                  label: 'Retail Price (₹) *',
                                  hint: '1499.00',
                                  controller: _priceController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  validator: (v) =>
                                      FormValidators.positiveNumber(v, 'Price'),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: AppTextField(
                                  label: 'Discounted Price (₹) (Optional)',
                                  hint: '1299.00',
                                  controller: _discountPriceController,
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: AppTextField(
                                  label: 'Current Warehouse Stock *',
                                  hint: '50',
                                  controller: _stockController,
                                  keyboardType: TextInputType.number,
                                  validator: FormValidators.positiveInteger,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: AppTextField(
                                  label: 'Low Stock Alert Threshold *',
                                  hint: '5',
                                  controller: _lowStockThresholdController,
                                  keyboardType: TextInputType.number,
                                  validator: FormValidators.positiveInteger,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  // Textile Attributes & Media
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Textile Specifications & Media',
                            style: AppTypography.headlineSmall,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          Row(
                            children: [
                              Expanded(
                                child: AppTextField(
                                  label: 'Material / Yarn',
                                  hint: '100% Combed Cotton',
                                  controller: _materialController,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: AppTextField(
                                  label: 'Fabric Specification',
                                  hint: '80s Count Handloom Weave',
                                  controller: _fabricInfoController,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: AppTextField(
                                  label: 'Weight (Grams)',
                                  hint: '550',
                                  controller: _weightController,
                                  keyboardType: TextInputType.number,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),

                          Row(
                            children: [
                              Expanded(
                                child: AppTextField(
                                  label: 'Available Sizes (Comma-separated)',
                                  hint: 'Free Size, S, M, L, XL, XXL',
                                  controller: _sizesController,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: AppTextField(
                                  label: 'Available Colours (Comma-separated)',
                                  hint: 'Natural White, Mustard, Indigo, Charcoal',
                                  controller: _coloursController,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Image Upload
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  children: [
                                    AppTextField(
                                      label: 'Primary Product Image URL',
                                      hint: 'https://... or upload image',
                                      controller: _imageUrlController,
                                      prefixIcon: const Icon(
                                        Icons.image_outlined,
                                        size: 20,
                                      ),
                                      onChanged: (_) => setState(() {}),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: AppButton(
                                        text: 'Upload Product Photo',
                                        padding: const EdgeInsets.symmetric(
                                          vertical: AppSpacing.md,
                                          horizontal: AppSpacing.md,
                                        ),
                                        icon: Icons.upload_file,
                                        variant: AppButtonVariant.outline,
                                        isLoading: _isUploadingImage,
                                        onPressed: _pickAndUploadImage,
                                        height: 36,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.lg),
                              Expanded(
                                flex: 1,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Preview',
                                      style: AppTypography.labelMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      height: 90,
                                      decoration: BoxDecoration(
                                        color: AppColors.warmCream,
                                        borderRadius: AppSpacing.roundedMd,
                                        border: Border.all(
                                          color: AppColors.border,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child: _imageUrlController.text.isNotEmpty
                                          ? Image.network(
                                              _imageUrlController.text,
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                              errorBuilder:
                                                  (
                                                    context,
                                                    error,
                                                    stackTrace,
                                                  ) => Center(
                                                    child: Text(
                                                      'Invalid link',
                                                      style: AppTypography
                                                          .captionSmall,
                                                    ),
                                                  ),
                                            )
                                          : Center(
                                              child: Text(
                                                'No photo',
                                                style:
                                                    AppTypography.captionSmall,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Flags & Status
                          Row(
                            children: [
                              Expanded(
                                child: CheckboxListTile(
                                  title: const Text('Featured Product'),
                                  subtitle: const Text(
                                    'Highlight on home storefront',
                                  ),
                                  value: _isFeatured,
                                  activeColor: AppColors.earthBrown,
                                  onChanged: (val) => setState(
                                    () => _isFeatured = val ?? false,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: CheckboxListTile(
                                  title: const Text('New Arrival Flag'),
                                  subtitle: const Text(
                                    'Display NEW badge on catalog',
                                  ),
                                  value: _isNewArrival,
                                  activeColor: AppColors.earthBrown,
                                  onChanged: (val) => setState(
                                    () => _isNewArrival = val ?? false,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Product Status',
                                      style: AppTypography.labelMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<String>(
                                      initialValue: _status,
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'ACTIVE',
                                          child: Text('Active (Visible)'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'INACTIVE',
                                          child: Text('Inactive (Draft)'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'OUT_OF_STOCK',
                                          child: Text('Out of Stock'),
                                        ),
                                      ],
                                      onChanged: (val) {
                                        if (val != null)
                                          setState(() => _status = val);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AppButton(
                        text: 'Cancel',
                        variant: AppButtonVariant.outline,
                        onPressed: () => context.go('/admin/products'),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      AppButton(
                        text: isEdit ? 'Update Product' : 'Save Product',
                        icon: Icons.check,
                        isLoading: _isSaving,
                        onPressed: _handleSave,
                      ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
