import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/presentation/providers/banner_provider.dart';

class BannerFormView extends ConsumerStatefulWidget {
  final int? bannerId;

  const BannerFormView({super.key, this.bannerId});

  @override
  ConsumerState<BannerFormView> createState() => _BannerFormViewState();
}

class _BannerFormViewState extends ConsumerState<BannerFormView> {
  final _formKey = GlobalKey<FormState>();

  final _titleController = TextEditingController();
  final _subtitleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _desktopImageController = TextEditingController();
  final _mobileImageController = TextEditingController();
  final _redirectUrlController = TextEditingController();
  final _displayOrderController = TextEditingController(text: '1');

  String _redirectType = 'CATEGORY';
  String _displayPosition = 'HOME_HERO';
  DateTime? _startDate;
  DateTime? _endDate;
  bool _isActive = true;

  bool _isLoadingInitial = false;
  bool _isSaving = false;
  bool _isUploadingDesktop = false;

  @override
  void initState() {
    super.initState();
    if (widget.bannerId != null) {
      _loadBannerData();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _descriptionController.dispose();
    _desktopImageController.dispose();
    _mobileImageController.dispose();
    _redirectUrlController.dispose();
    _displayOrderController.dispose();
    super.dispose();
  }

  Future<void> _loadBannerData() async {
    setState(() => _isLoadingInitial = true);
    try {
      final repo = ref.read(bannerRepositoryProvider);
      final banner = await repo.getBannerById(widget.bannerId!);
      _titleController.text = banner.title;
      _subtitleController.text = banner.subtitle ?? '';
      _descriptionController.text = banner.description ?? '';
      _desktopImageController.text = banner.desktopImageUrl;
      _mobileImageController.text = banner.mobileImageUrl ?? '';
      _redirectType = banner.redirectType;
      _redirectUrlController.text = banner.redirectUrl ?? '';
      _displayPosition = banner.displayPosition;
      _displayOrderController.text = banner.displayOrder.toString();
      _startDate = banner.startDate;
      _endDate = banner.endDate;
      _isActive = banner.active;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to load banner: $e')));
      }
    } finally {
      if (mounted) setState(() => _isLoadingInitial = false);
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
      setState(() => _isUploadingDesktop = true);
      try {
        final repo = ref.read(bannerRepositoryProvider);
        final url = await repo.uploadBannerImage(file.bytes!, file.name);
        _desktopImageController.text = url;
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
        if (mounted) setState(() => _isUploadingDesktop = false);
      }
    }
  }

  Future<void> _handleSave() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(bannerRepositoryProvider);
      final data = {
        'title': _titleController.text.trim(),
        'subtitle': _subtitleController.text.trim().isNotEmpty
            ? _subtitleController.text.trim()
            : null,
        'description': _descriptionController.text.trim().isNotEmpty
            ? _descriptionController.text.trim()
            : null,
        'desktopImageUrl': _desktopImageController.text.trim(),
        'mobileImageUrl': _mobileImageController.text.trim().isNotEmpty
            ? _mobileImageController.text.trim()
            : null,
        'redirectType': _redirectType,
        'redirectUrl': _redirectUrlController.text.trim().isNotEmpty
            ? _redirectUrlController.text.trim()
            : null,
        'displayPosition': _displayPosition,
        'displayOrder': int.tryParse(_displayOrderController.text) ?? 1,
        'startDate': _startDate?.toIso8601String(),
        'endDate': _endDate?.toIso8601String(),
        'isActive': _isActive,
        'active': _isActive,
      };

      if (widget.bannerId != null) {
        await repo.updateBanner(widget.bannerId!, data);
      } else {
        await repo.createBanner(data);
      }

      ref.invalidate(bannersListProvider);
      if (mounted) {
        context.go('/admin/banners');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to save banner: $e')));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isEdit = widget.bannerId != null;

    return AdminLayout(
      title: isEdit ? 'Edit Promotional Banner' : 'Create Promotional Banner',
      subtitle:
          'Configure creative imagery, scheduling, and navigation redirection',
      breadcrumbs: [
        'KKV Cotton',
        'Banners',
        isEdit ? 'Edit Banner' : 'Create Banner',
      ],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: _isLoadingInitial
          ? const LoadingIndicator(message: 'Loading banner details...')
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
                            'Banner Creatives & Media',
                            style: AppTypography.headlineSmall,
                          ),
                          const SizedBox(height: AppSpacing.xs),
                          Text(
                            'Provide high-resolution desktop and mobile textile banner assets',
                            style: AppTypography.bodySmall,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Desktop Image Input with file upload & preview
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: 3,
                                child: Column(
                                  children: [
                                    AppTextField(
                                      label: 'Desktop Banner Image URL *',
                                      hint: 'https://... or upload local image',
                                      controller: _desktopImageController,
                                      prefixIcon: const Icon(
                                        Icons.link,
                                        size: 20,
                                      ),
                                      validator: (v) => FormValidators.required(
                                        v,
                                        'Desktop image URL is required',
                                      ),
                                      onChanged: (_) => setState(() {}),
                                    ),
                                    const SizedBox(height: AppSpacing.sm),
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: AppButton(
                                        text: 'Upload Desktop Image File',
                                        padding: const EdgeInsets.symmetric(
                                          vertical: AppSpacing.md,
                                          horizontal: AppSpacing.md,
                                        ),
                                        icon: Icons.upload_file,
                                        variant: AppButtonVariant.outline,
                                        isLoading: _isUploadingDesktop,
                                        onPressed: _pickAndUploadImage,
                                        height: 36,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.lg),
                              // Live Preview Box
                              Expanded(
                                flex: 2,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Asset Preview',
                                      style: AppTypography.labelMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    Container(
                                      height: 120,
                                      decoration: BoxDecoration(
                                        color: AppColors.warmCream,
                                        borderRadius: AppSpacing.roundedMd,
                                        border: Border.all(
                                          color: AppColors.border,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      child:
                                          _desktopImageController
                                              .text
                                              .isNotEmpty
                                          ? Image.network(
                                              _desktopImageController.text,
                                              fit: BoxFit.cover,
                                              width: double.infinity,
                                              errorBuilder:
                                                  (
                                                    context,
                                                    error,
                                                    stackTrace,
                                                  ) => Center(
                                                    child: Text(
                                                      'Invalid image link',
                                                      style:
                                                          AppTypography.caption,
                                                    ),
                                                  ),
                                            )
                                          : Center(
                                              child: Text(
                                                'No image selected',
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

                          AppTextField(
                            label: 'Mobile Banner Image URL (Optional)',
                            hint: 'Optimized vertical or compact banner creative for mobile viewports',
                            controller: _mobileImageController,
                            prefixIcon: const Icon(
                              Icons.phone_android,
                              size: 20,
                            ),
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
                            'Banner Content & Placement',
                            style: AppTypography.headlineSmall,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          AppTextField(
                            label: 'Banner Title *',
                            hint: 'e.g. Festive Handloom Sarees Collection',
                            controller: _titleController,
                            validator: (v) => FormValidators.required(
                              v,
                              'Banner title is required',
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),

                          AppTextField(
                            label: 'Subtitle (Optional)',
                            hint: 'e.g. Direct from Master Weavers - Flat 20% Off',
                            controller: _subtitleController,
                          ),
                          const SizedBox(height: AppSpacing.md),

                          AppTextField(
                            label: 'Description (Optional)',
                            hint: 'Additional context or promotional terms',
                            controller: _descriptionController,
                            maxLines: 3,
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Display Position',
                                      style: AppTypography.labelMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<String>(
                                      initialValue: _displayPosition,
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'HOME_HERO',
                                          child: Text('Home Hero Carousel'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'HOME_PROMO',
                                          child: Text('Home Promotional Strip'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'COLLECTION_HEADER',
                                          child: Text('Collection Header'),
                                        ),
                                      ],
                                      onChanged: (val) {
                                        if (val != null)
                                          setState(
                                            () => _displayPosition = val,
                                          );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: AppTextField(
                                  label: 'Display Order *',
                                  hint: 'e.g. 1, 2, 3',
                                  controller: _displayOrderController,
                                  keyboardType: TextInputType.number,
                                  validator: FormValidators.positiveInteger,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Redirect Target Type',
                                      style: AppTypography.labelMedium,
                                    ),
                                    const SizedBox(height: 6),
                                    DropdownButtonFormField<String>(
                                      initialValue: _redirectType,
                                      items: const [
                                        DropdownMenuItem(
                                          value: 'CATEGORY',
                                          child: Text('Category Page'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'PRODUCT',
                                          child: Text('Specific Product'),
                                        ),
                                        DropdownMenuItem(
                                          value: 'EXTERNAL',
                                          child: Text('External Custom URL'),
                                        ),
                                      ],
                                      onChanged: (val) {
                                        if (val != null)
                                          setState(() => _redirectType = val);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: AppTextField(
                                  label: 'Redirect Target Value *',
                                  hint: 'Slug or URL, e.g. /category/pure-cotton-sarees',
                                  controller: _redirectUrlController,
                                  validator: (v) => FormValidators.required(
                                    v,
                                    'Redirect target is required',
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Scheduling & Status
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.date_range, size: 18),
                                  label: Text(
                                    _startDate != null
                                        ? 'Start: ${DateFormatter.formatDate(_startDate)}'
                                        : 'Set Start Date (Optional)',
                                  ),
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _startDate ?? DateTime.now(),
                                      firstDate: DateTime(2025),
                                      lastDate: DateTime(2030),
                                    );
                                    if (picked != null)
                                      setState(() => _startDate = picked);
                                  },
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.event_busy, size: 18),
                                  label: Text(
                                    _endDate != null
                                        ? 'End: ${DateFormatter.formatDate(_endDate)}'
                                        : 'Set End Date (Optional)',
                                  ),
                                  onPressed: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate:
                                          _endDate ??
                                          DateTime.now().add(
                                            const Duration(days: 30),
                                          ),
                                      firstDate: DateTime(2025),
                                      lastDate: DateTime(2030),
                                    );
                                    if (picked != null)
                                      setState(() => _endDate = picked);
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.lg),

                          // Active Switch
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Banner Active Status',
                              style: AppTypography.titleSmall.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'When enabled, this banner is displayed live to storefront visitors',
                              style: AppTypography.bodySmall,
                            ),
                            value: _isActive,
                            activeThumbColor: AppColors.earthBrown,
                            onChanged: (val) => setState(() => _isActive = val),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: AppSpacing.xl),

                  // Actions
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      AppButton(
                        text: 'Cancel',
                        variant: AppButtonVariant.outline,
                        onPressed: () => context.go('/admin/banners'),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      AppButton(
                        text: isEdit ? 'Save Changes' : 'Publish Banner',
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
