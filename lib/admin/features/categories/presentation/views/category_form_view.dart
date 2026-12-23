import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/categories/presentation/providers/category_provider.dart';

class CategoryFormView extends ConsumerStatefulWidget {
  final int? categoryId;

  const CategoryFormView({super.key, this.categoryId});

  @override
  ConsumerState<CategoryFormView> createState() => _CategoryFormViewState();
}

class _CategoryFormViewState extends ConsumerState<CategoryFormView> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _slugController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _imageUrlController = TextEditingController();
  final _displayOrderController = TextEditingController(text: '1');
  final _metaTitleController = TextEditingController();
  final _metaDescriptionController = TextEditingController();

  int? _selectedParentId;
  bool _isActive = true;

  bool _isLoadingInitial = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;

  @override
  void initState() {
    super.initState();
    if (widget.categoryId != null) {
      _loadCategoryData();
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _slugController.dispose();
    _descriptionController.dispose();
    _imageUrlController.dispose();
    _displayOrderController.dispose();
    _metaTitleController.dispose();
    _metaDescriptionController.dispose();
    super.dispose();
  }

  Future<void> _loadCategoryData() async {
    setState(() => _isLoadingInitial = true);
    try {
      final repo = ref.read(categoryRepositoryProvider);
      final cat = await repo.getCategoryById(widget.categoryId!);
      _nameController.text = cat.name;
      _slugController.text = cat.slug;
      _descriptionController.text = cat.description ?? '';
      _imageUrlController.text = cat.imageUrl ?? '';
      _displayOrderController.text = cat.displayOrder.toString();
      _metaTitleController.text = cat.metaTitle ?? '';
      _metaDescriptionController.text = cat.metaDescription ?? '';
      _selectedParentId = cat.parentId;
      _isActive = cat.active;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Failed to load category: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoadingInitial = false);
    }
  }

  void _onNameChanged(String value) {
    if (widget.categoryId == null) {
      // Auto-generate slug from name in creation mode
      final generatedSlug = value
          .toLowerCase()
          .replaceAll(RegExp(r'[^a-z0-9\s-]'), '')
          .replaceAll(RegExp(r'\s+'), '-');
      _slugController.text = generatedSlug;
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
        final repo = ref.read(categoryRepositoryProvider);
        final url = await repo.uploadCategoryImage(file.bytes!, file.name);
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

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(categoryRepositoryProvider);
      final data = {
        'name': _nameController.text.trim(),
        'slug': _slugController.text.trim(),
        'description': _descriptionController.text.trim().isNotEmpty
            ? _descriptionController.text.trim()
            : null,
        'parentId': _selectedParentId,
        'imageUrl': _imageUrlController.text.trim().isNotEmpty
            ? _imageUrlController.text.trim()
            : null,
        'displayOrder': int.tryParse(_displayOrderController.text) ?? 1,
        'metaTitle': _metaTitleController.text.trim().isNotEmpty
            ? _metaTitleController.text.trim()
            : null,
        'metaDescription': _metaDescriptionController.text.trim().isNotEmpty
            ? _metaDescriptionController.text.trim()
            : null,
        'isActive': _isActive,
        'active': _isActive,
      };

      if (widget.categoryId != null) {
        await repo.updateCategory(widget.categoryId!, data);
      } else {
        await repo.createCategory(data);
      }

      ref.invalidate(categoriesListProvider);
      ref.invalidate(allCategoriesDropdownProvider);

      if (mounted) {
        context.go('/admin/categories');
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

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final allCatsAsync = ref.watch(allCategoriesDropdownProvider);
    final isEdit = widget.categoryId != null;

    return AdminLayout(
      title: isEdit ? 'Edit Category' : 'Create New Category',
      subtitle: 'Define taxonomic grouping, navigation hierarchy, and SEO tags',
      breadcrumbs: [
        'KKV Cotton',
        'Categories',
        isEdit ? 'Edit Category' : 'New Category',
      ],
      backLabel: 'Back to Categories',
      onBack: () => context.go('/admin/categories'),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: _isLoadingInitial
          ? const LoadingIndicator(message: 'Loading category details...')
          : Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Category Details',
                            style: AppTypography.headlineSmall,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          Row(
                            children: [
                              Expanded(
                                flex: 2,
                                child: AppTextField(
                                  label: 'Category Name *',
                                  hint: 'e.g. Pure Cotton Sarees',
                                  controller: _nameController,
                                  onChanged: _onNameChanged,
                                  validator: (v) => FormValidators.required(
                                    v,
                                    'Category name is required',
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                flex: 2,
                                child: AppTextField(
                                  label: 'URL Slug *',
                                  hint: 'pure-cotton-sarees',
                                  controller: _slugController,
                                  validator: (v) => FormValidators.required(
                                    v,
                                    'URL slug is required',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),

                          // Parent Category Selection
                          allCatsAsync.when(
                            loading: () => const SizedBox(),
                            error: (_, _) => const SizedBox(),
                            data: (cats) {
                              final eligibleParents = cats
                                  .where((c) => c.id != widget.categoryId)
                                  .toList();
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  AppFormDropdown<int?>(
                                    label: 'Parent Category (Optional)',
                                    hint: 'None (Root Category)',
                                    value: _selectedParentId,
                                    items: [
                                      const DropdownMenuItem<int?>(
                                        value: null,
                                        child: Text('None (Root Category)'),
                                      ),
                                      for (final c in eligibleParents)
                                        DropdownMenuItem<int?>(
                                          value: c.id,
                                          child: Text(
                                            c.name,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                    ],
                                    onChanged: (val) =>
                                        setState(() => _selectedParentId = val),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                ],
                              );
                            },
                          ),

                          AppTextField(
                            label: 'Description',
                            hint: 'Elaborate on weave types, thread counts, or occasion suits',
                            controller: _descriptionController,
                            maxLines: 3,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Image Upload & URL
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  children: [
                                    AppTextField(
                                      label: 'Category Thumbnail Image URL',
                                      hint: 'https://... or upload local image asset',
                                      controller: _imageUrlController,
                                      prefixIcon: const Icon(
                                        Icons.image,
                                        size: 20,
                                      ),
                                      onChanged: (_) => setState(() {}),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: AppButton(
                                        text: 'Upload Category Image',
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
                                      'Image Preview',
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
                                                      style:
                                                          AppTypography.caption,
                                                    ),
                                                  ),
                                            )
                                          : Center(
                                              child: Text(
                                                'No image',
                                                style: AppTypography.caption,
                                              ),
                                            ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          Row(
                            children: [
                              Expanded(
                                child: AppTextField(
                                  label: 'Display Order *',
                                  hint: '1, 2, 3...',
                                  controller: _displayOrderController,
                                  keyboardType: TextInputType.number,
                                  validator: FormValidators.positiveInteger,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.lg),
                              Expanded(
                                child: SwitchListTile(
                                  title: Text(
                                    'Active Status',
                                    style: AppTypography.titleSmall.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Visible on storefront',
                                    style: AppTypography.bodySmall,
                                  ),
                                  value: _isActive,
                                  activeThumbColor: AppColors.earthBrown,
                                  onChanged: (val) =>
                                      setState(() => _isActive = val),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.lg),

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Search Engine Optimization (SEO)',
                            style: AppTypography.headlineSmall,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          AppTextField(
                            label: 'SEO Meta Title',
                            hint: 'e.g. Pure Cotton Sarees Online - KKV Cotton',
                            controller: _metaTitleController,
                          ),
                          const SizedBox(height: AppSpacing.md),

                          AppTextField(
                            label: 'SEO Meta Description',
                            hint: 'Explore our premium collection of authentic pure cotton sarees...',
                            controller: _metaDescriptionController,
                            maxLines: 2,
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
                        onPressed: () => context.go('/admin/categories'),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      AppButton(
                        text: isEdit ? 'Update Category' : 'Save Category',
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
