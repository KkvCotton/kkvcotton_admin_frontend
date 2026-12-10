import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/banners/presentation/providers/banner_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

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
  bool _isToggling = false;
  bool _isDeleting = false;
  bool _isUploadingDesktop = false;
  bool _isUploadingMobile = false;
  bool _showManualUrls = false;

  static final DateFormat _inputDateFormat = DateFormat('dd-MM-yyyy');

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
      _startDate = banner.startDate?.toLocal();
      _endDate = banner.endDate?.toLocal();
      _isActive = banner.active;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load banner: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoadingInitial = false);
    }
  }

  String _inferRedirectType(String route) {
    final trimmed = route.trim().toLowerCase();
    if (trimmed.startsWith('/categor') || trimmed.startsWith('/collection')) {
      return 'CATEGORY';
    }
    if (trimmed.startsWith('/product')) {
      return 'PRODUCT';
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return 'EXTERNAL';
    }
    return _redirectType;
  }

  Future<void> _pickAndUploadImage({bool isMobile = false}) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );

    if (result == null || result.files.single.bytes == null) return;
    final file = result.files.single;

    if (file.size > 2 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.warning,
            content: Text('Image exceeds the 2 MB maximum size limit.'),
          ),
        );
      }
      return;
    }

    setState(() {
      if (isMobile) {
        _isUploadingMobile = true;
      } else {
        _isUploadingDesktop = true;
      }
    });

    try {
      final url = await ref
          .read(bannerRepositoryProvider)
          .uploadBannerImage(file.bytes!, file.name);
      if (mounted) {
        setState(() {
          if (isMobile) {
            _mobileImageController.text = url;
          } else {
            _desktopImageController.text = url;
          }
        });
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
      if (mounted) {
        setState(() {
          if (isMobile) {
            _isUploadingMobile = false;
          } else {
            _isUploadingDesktop = false;
          }
        });
      }
    }
  }

  Future<void> _pickDate({required bool isStart}) async {
    final initial = isStart
        ? (_startDate ?? DateTime.now())
        : (_endDate ??
              (_startDate ?? DateTime.now()).add(const Duration(days: 30)));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(2035, 12, 31),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: AppColors.earthBrown,
                  onPrimary: Colors.white,
                  surface: AppColors.surface,
                  onSurface: AppColors.deepCharcoal,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null && mounted) {
      setState(() {
        if (isStart) {
          _startDate = DateTime(picked.year, picked.month, picked.day, 0, 0, 0);
        } else {
          _endDate = DateTime(picked.year, picked.month, picked.day, 23, 59, 59);
        }
      });
    }
  }

  Future<void> _handleSave({required bool publishActive}) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    if (_desktopImageController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Please upload a desktop banner image or enter an image URL.'),
        ),
      );
      return;
    }

    if (_startDate != null &&
        _endDate != null &&
        _endDate!.isBefore(_startDate!)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.error,
          content: Text('End date must be on or after the start date.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final repo = ref.read(bannerRepositoryProvider);
      final routeValue = _redirectUrlController.text.trim();
      final effectiveRedirectType = _inferRedirectType(routeValue);

      final data = <String, dynamic>{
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
        'redirectType': effectiveRedirectType,
        'redirectUrl': routeValue.isNotEmpty ? routeValue : null,
        'displayPosition': _displayPosition,
        'displayOrder': int.tryParse(_displayOrderController.text.trim()) ?? 1,
        'startDate': _startDate?.toUtc().toIso8601String(),
        'endDate': _endDate?.toUtc().toIso8601String(),
        'active': publishActive,
      };

      if (widget.bannerId != null) {
        await repo.updateBanner(widget.bannerId!, data);
      } else {
        await repo.createBanner(data);
      }

      ref.invalidate(bannersListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              publishActive
                  ? 'Banner published successfully.'
                  : 'Banner saved as draft.',
            ),
            backgroundColor: AppColors.deepCharcoal,
          ),
        );
        context.go('/admin/banners');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to save banner: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _handleTogglePause() async {
    if (widget.bannerId == null || _isToggling) return;
    final nextActive = !_isActive;
    setState(() => _isToggling = true);
    try {
      await ref
          .read(bannerRepositoryProvider)
          .toggleBannerStatus(widget.bannerId!, nextActive);
      ref.invalidate(bannersListProvider);
      if (mounted) {
        setState(() => _isActive = nextActive);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              nextActive
                  ? 'Campaign resumed and live.'
                  : 'Campaign paused from storefront rotation.',
            ),
            backgroundColor: AppColors.deepCharcoal,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to update status: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isToggling = false);
    }
  }

  Future<void> _handleDeleteBanner() async {
    if (widget.bannerId == null || _isDeleting) return;
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Delete Banner',
      message:
          'Permanently delete "${_titleController.text.trim()}" and remove it from the storefront?',
      confirmLabel: 'Delete Banner',
      isDestructive: true,
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);
    try {
      await ref.read(bannerRepositoryProvider).deleteBanner(widget.bannerId!);
      ref.invalidate(bannersListProvider);
      if (mounted) context.go('/admin/banners');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to delete banner: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isDeleting = false);
    }
  }

  String _formatPositionLabel(String raw) {
    switch (raw.toUpperCase()) {
      case 'HOME_HERO':
        return 'Home Hero';
      case 'HOME_PROMO':
        return 'Home Promo';
      case 'COLLECTION_HEADER':
        return 'Category Strip';
      default:
        return raw.replaceAll('_', ' ');
    }
  }

  Widget _buildEditStatusBadge() {
    final now = DateTime.now();
    final String statusText;
    final Color bgColor;
    final Color textColor;

    if (!_isActive) {
      statusText = 'Paused';
      bgColor = AppColors.surfaceVariant;
      textColor = AppColors.textSecondary;
    } else if (_startDate != null && _startDate!.isAfter(now)) {
      statusText = 'Scheduled';
      bgColor = AppColors.warningLight;
      textColor = AppColors.warningDark;
    } else if (_endDate != null && _endDate!.isBefore(now)) {
      statusText = 'Expired';
      bgColor = AppColors.errorLight;
      textColor = AppColors.error;
    } else {
      statusText = 'Active';
      bgColor = AppColors.successLight;
      textColor = AppColors.success;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppSpacing.roundedFull,
      ),
      child: Text(
        '$statusText • ${_formatPositionLabel(_displayPosition)}',
        style: AppTypography.labelSmall.copyWith(
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isEdit = widget.bannerId != null;

    return AdminLayout(
      title: isEdit ? 'Edit Banner' : 'Create Storefront Banner',
      subtitle: isEdit
          ? 'Update hero campaign copy, swap artwork, or remove this banner from the storefront rotation.'
          : 'Upload campaign artwork, configure target placement, and schedule active dates for the storefront.',
      breadcrumbs: [
        'Banners',
        isEdit ? 'Edit Banner' : 'New Storefront Campaign',
      ],
      backLabel: 'Back to Banners',
      onBack: () => context.go('/admin/banners'),
      primaryAction: isEdit ? _buildEditStatusBadge() : null,
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: _isLoadingInitial
          ? const LoadingIndicator(message: 'Loading banner details...')
          : Form(
              key: _formKey,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isTwoCol = constraints.maxWidth >= 880;

                  final leftColumn = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildCampaignDetailsCard(isTwoCol, isEdit),
                      const SizedBox(height: AppSpacing.md),
                      _buildArtworkCard(isEdit),
                    ],
                  );

                  final rightColumn = Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isEdit) ...[
                        _buildEditScheduleStatusCard(),
                        const SizedBox(height: AppSpacing.md),
                        _buildEditActions(),
                        const SizedBox(height: AppSpacing.md),
                        _buildDangerZoneCard(),
                      ] else ...[
                        _buildPlacementScheduleCard(),
                        const SizedBox(height: AppSpacing.md),
                        _buildActions(isEdit),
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
            ),
    );
  }

  Widget _buildCampaignDetailsCard(bool isTwoCol, bool isEdit) {
    final titleField = _LabeledField(
      label: 'Banner Title',
      child: TextFormField(
        controller: _titleController,
        validator: (v) =>
            FormValidators.required(v, 'Banner title is required'),
        decoration: _fieldDecoration('e.g. Winter Organic Mulmul Collection'),
      ),
    );

    final subtitleField = _LabeledField(
      label: 'Subtitle / Callout',
      child: TextFormField(
        controller: _subtitleController,
        decoration:
            _fieldDecoration('e.g. Handwoven in Coimbatore • GOTS Certified'),
      ),
    );

    final routeField = _LabeledField(
      label: isEdit ? 'Target Route' : 'Target Route / Deep Link',
      child: TextFormField(
        controller: _redirectUrlController,
        decoration: _fieldDecoration('e.g. /categories/cotton-sarees'),
      ),
    );

    final ctaField = _LabeledField(
      label: isEdit ? 'CTA Label' : 'CTA Button Label',
      child: TextFormField(
        controller: _descriptionController,
        decoration: _fieldDecoration('e.g. Shop Collection'),
      ),
    );

    return _SectionCard(
      title: 'Campaign Details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          titleField,
          const SizedBox(height: 16),
          subtitleField,
          const SizedBox(height: 16),
          if (isTwoCol)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: routeField),
                const SizedBox(width: 14),
                Expanded(child: ctaField),
              ],
            )
          else ...[
            routeField,
            const SizedBox(height: 16),
            ctaField,
          ],
        ],
      ),
    );
  }

  Widget _buildArtworkCard(bool isEdit) {
    final hasDesktopImage = _desktopImageController.text.trim().isNotEmpty;

    return _SectionCard(
      title: isEdit ? 'Current Artwork' : 'Banner Artwork',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (!hasDesktopImage)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
              decoration: BoxDecoration(
                color: AppColors.warmCream.withValues(alpha: 0.5),
                borderRadius: AppSpacing.roundedLg,
                border: Border.all(
                  color: AppColors.border,
                  width: 1.2,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.cloud_upload_outlined,
                    size: 28,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Upload Desktop & Mobile Banner',
                    style: AppTypography.titleSmall.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Recommended 1920x720px JPG or WebP (max 2 MB).',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  OutlinedButton(
                    onPressed: _isUploadingDesktop
                        ? null
                        : () => _pickAndUploadImage(isMobile: false),
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.deepCharcoal,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 10,
                      ),
                      textStyle: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.deepCharcoal,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                    child: _isUploadingDesktop
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.earthBrown,
                            ),
                          )
                        : const Text('Select Image'),
                  ),
                ],
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  height: isEdit ? 195 : 180,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: AppSpacing.roundedLg,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(
                        _desktopImageController.text.trim(),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Center(
                          child: Text(
                            'Invalid desktop image link',
                            style: AppTypography.bodySmall,
                          ),
                        ),
                      ),
                      if (!isEdit) ...[
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.earthBrownDark,
                              borderRadius: AppSpacing.roundedFull,
                            ),
                            child: Text(
                              'Desktop Creative',
                              style: AppTypography.captionSmall.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: 10,
                          right: 10,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _isUploadingDesktop
                                    ? null
                                    : () => _pickAndUploadImage(isMobile: false),
                                icon: const Icon(Icons.refresh, size: 14),
                                label: const Text('Replace'),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: AppColors.surface,
                                  foregroundColor: AppColors.deepCharcoal,
                                  side: const BorderSide(color: AppColors.border),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  minimumSize: const Size(0, 30),
                                ),
                              ),
                              const SizedBox(width: 6),
                              IconButton(
                                onPressed: () => setState(
                                  () => _desktopImageController.clear(),
                                ),
                                icon: const Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Colors.white,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor:
                                      Colors.black.withValues(alpha: 0.55),
                                  minimumSize: const Size(30, 30),
                                  padding: EdgeInsets.zero,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (isEdit) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      OutlinedButton(
                        onPressed: _isUploadingDesktop
                            ? null
                            : () => _pickAndUploadImage(isMobile: false),
                        style: OutlinedButton.styleFrom(
                          backgroundColor: AppColors.surface,
                          foregroundColor: AppColors.deepCharcoal,
                          side: const BorderSide(color: AppColors.border),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          textStyle: AppTypography.labelSmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.deepCharcoal,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppSpacing.roundedMd,
                          ),
                        ),
                        child: Text(
                          _isUploadingDesktop ? 'Uploading...' : 'Replace Image',
                        ),
                      ),
                      const SizedBox(width: 14),
                      TextButton(
                        onPressed: () =>
                            setState(() => _desktopImageController.clear()),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.error,
                          textStyle: AppTypography.labelSmall.copyWith(
                            fontWeight: FontWeight.w600,
                            color: AppColors.error,
                          ),
                        ),
                        child: const Text('Remove'),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              InkWell(
                onTap: () => setState(() => _showManualUrls = !_showManualUrls),
                child: Text(
                  _showManualUrls
                      ? 'Hide image URLs & mobile asset'
                      : '+ Paste image URL or add mobile banner',
                  style: AppTypography.captionBold.copyWith(
                    color: AppColors.earthBrown,
                  ),
                ),
              ),
              if (_mobileImageController.text.trim().isNotEmpty)
                Text(
                  'Mobile image attached',
                  style: AppTypography.caption.copyWith(
                    color: AppColors.success,
                    fontWeight: FontWeight.w600,
                  ),
                ),
            ],
          ),
          if (_showManualUrls) ...[
            const SizedBox(height: 14),
            _LabeledField(
              label: 'Desktop Banner Image URL',
              child: TextFormField(
                controller: _desktopImageController,
                onChanged: (_) => setState(() {}),
                decoration: _fieldDecoration('https://... desktop banner URL'),
              ),
            ),
            const SizedBox(height: 12),
            _LabeledField(
              label: 'Mobile Banner Image URL (Optional)',
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _mobileImageController,
                      onChanged: (_) => setState(() {}),
                      decoration:
                          _fieldDecoration('https://... mobile banner URL'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: _isUploadingMobile
                        ? null
                        : () => _pickAndUploadImage(isMobile: true),
                    child: Text(_isUploadingMobile ? 'Uploading...' : 'Upload'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEditScheduleStatusCard() {
    return _SectionCard(
      title: 'Schedule & Status',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFormDropdown<bool>(
            label: 'Status',
            hint: 'Select status',
            value: _isActive,
            items: const [
              DropdownMenuItem<bool>(value: true, child: Text('Active')),
              DropdownMenuItem<bool>(value: false, child: Text('Paused')),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _isActive = val);
            },
          ),
          const SizedBox(height: 16),
          _LabeledField(
            label: 'Display Priority',
            child: TextFormField(
              controller: _displayOrderController,
              keyboardType: TextInputType.number,
              validator: FormValidators.positiveInteger,
              decoration: _fieldDecoration('1'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditActions() {
    final busy = _isSaving || _isToggling || _isDeleting;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: busy ? null : () => _handleSave(publishActive: _isActive),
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
              : const Text('Save Changes'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: busy ? null : _handleTogglePause,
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
          child: _isToggling
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: AppColors.deepCharcoal,
                  ),
                )
              : Text(_isActive ? 'Pause Campaign' : 'Resume Campaign'),
        ),
      ],
    );
  }

  Widget _buildDangerZoneCard() {
    final busy = _isSaving || _isToggling || _isDeleting;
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
            'Permanently remove this banner and unpublish it from the storefront.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: busy ? null : _handleDeleteBanner,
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
            label: Text(_isDeleting ? 'Deleting...' : 'Delete Banner'),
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

  Widget _buildPlacementScheduleCard() {
    return _SectionCard(
      title: 'Placement & Schedule',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFormDropdown<String>(
            label: 'Position',
            hint: 'Select position',
            value: _displayPosition,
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
                child: Text('Category Strip'),
              ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _displayPosition = val);
            },
          ),
          const SizedBox(height: 16),
          _LabeledField(
            label: 'Display Priority',
            child: TextFormField(
              controller: _displayOrderController,
              keyboardType: TextInputType.number,
              validator: FormValidators.positiveInteger,
              decoration: _fieldDecoration('1'),
            ),
          ),
          const SizedBox(height: 16),
          _LabeledField(
            label: 'Start Date',
            child: _DatePickerField(
              valueText: _startDate != null
                  ? _inputDateFormat.format(_startDate!)
                  : '',
              hintText: 'dd-mm-yyyy (Optional)',
              onTap: () => _pickDate(isStart: true),
              onClear: _startDate != null
                  ? () => setState(() => _startDate = null)
                  : null,
            ),
          ),
          const SizedBox(height: 16),
          _LabeledField(
            label: 'End Date',
            child: _DatePickerField(
              valueText:
                  _endDate != null ? _inputDateFormat.format(_endDate!) : '',
              hintText: 'dd-mm-yyyy (Optional)',
              onTap: () => _pickDate(isStart: false),
              onClear: _endDate != null
                  ? () => setState(() => _endDate = null)
                  : null,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(bool isEdit) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: _isSaving ? null : () => _handleSave(publishActive: true),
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
              : Text(isEdit ? 'Publish / Save Changes' : 'Publish Banner'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _isSaving ? null : () => _handleSave(publishActive: false),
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
          child: const Text('Save as Draft'),
        ),
        if (isEdit && !_isActive) ...[
          const SizedBox(height: 8),
          Center(
            child: Text(
              'Currently saved as Draft',
              style: AppTypography.caption.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ),
        ],
      ],
    );
  }

  InputDecoration _fieldDecoration(String hint) {
    return AppInputDecorations.form(hint: hint);
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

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
          Text(
            title,
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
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

class _DatePickerField extends StatelessWidget {
  final String valueText;
  final String hintText;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DatePickerField({
    required this.valueText,
    required this.hintText,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = valueText.isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedMd,
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                hasValue ? valueText : hintText,
                style: AppTypography.bodySmall.copyWith(
                  color:
                      hasValue ? AppColors.deepCharcoal : AppColors.textTertiary,
                  fontWeight: hasValue ? FontWeight.w500 : FontWeight.w400,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (onClear != null)
              InkWell(
                onTap: onClear,
                child: const Padding(
                  padding: EdgeInsets.only(right: 6),
                  child: Icon(
                    Icons.close,
                    size: 16,
                    color: AppColors.textTertiary,
                  ),
                ),
              ),
            const Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: AppColors.deepCharcoal,
            ),
          ],
        ),
      ),
    );
  }
}
