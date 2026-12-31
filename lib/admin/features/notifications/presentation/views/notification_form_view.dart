import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/providers/notification_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_brand_logo.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class NotificationFormView extends ConsumerStatefulWidget {
  final int? broadcastId;

  const NotificationFormView({super.key, this.broadcastId});

  @override
  ConsumerState<NotificationFormView> createState() =>
      _NotificationFormViewState();
}

class _NotificationFormViewState extends ConsumerState<NotificationFormView> {
  static const int _maxBodyLength = 240;
  static final NumberFormat _countFormat = NumberFormat.decimalPattern();

  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _messageController = TextEditingController();
  final _targetRouteController = TextEditingController();

  String _category = 'OFFERS';
  String _audience = 'ALL_CUSTOMERS';
  final Set<String> _selectedChannels = {'IN_APP', 'EMAIL'};
  String _actionType = 'SEND_NOW';
  DateTime? _scheduledAt;
  String? _imageUrl;

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;

  static const List<String> _presetImages = [
    'assets/images/auth_loom_hero.jpg',
    'assets/images/auth_linen_hero.jpg',
    'assets/images/auth_farm_hero.jpg',
  ];

  bool get _isEdit => widget.broadcastId != null;

  @override
  void initState() {
    super.initState();
    if (_isEdit) {
      _loadExisting();
    }
  }

  Future<void> _loadExisting() async {
    setState(() => _isLoading = true);
    try {
      final item = await ref
          .read(notificationRepositoryProvider)
          .getBroadcastById(widget.broadcastId!);
      if (!mounted) return;
      _titleController.text = item.title;
      _messageController.text = item.message;
      _targetRouteController.text = item.targetRoute ?? '';
      final parsedChannels = item.channel
          .split(',')
          .map((e) => e.trim().toUpperCase())
          .map((e) => e == 'PUSH' ? 'IN_APP' : e)
          .where((e) => e.isNotEmpty)
          .toSet();
      setState(() {
        _category = item.category;
        _audience = item.audience;
        _selectedChannels
          ..clear()
          ..addAll(parsedChannels.isEmpty ? {'IN_APP'} : parsedChannels);
        _scheduledAt = item.scheduledAt?.toLocal();
        _imageUrl = item.imageUrl;
        _actionType = item.status == 'SCHEDULED' ? 'SCHEDULE' : 'SEND_NOW';
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.error,
          content: Text('Failed to load notification: $e'),
        ),
      );
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _messageController.dispose();
    _targetRouteController.dispose();
    super.dispose();
  }

  Future<void> _pickScheduleDateTime() async {
    final now = DateTime.now();
    final base = _scheduledAt ?? now.add(const Duration(hours: 2));
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: base.isAfter(now) ? base : now,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(base),
    );
    if (!mounted) return;

    setState(() {
      _scheduledAt = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime?.hour ?? 10,
        pickedTime?.minute ?? 0,
      );
    });
  }

  void _toggleChannel(String channel) {
    setState(() {
      if (_selectedChannels.contains(channel)) {
        if (_selectedChannels.length > 1) {
          _selectedChannels.remove(channel);
        }
      } else {
        _selectedChannels.add(channel);
      }
    });
  }

  Future<void> _pickAndUploadImage() async {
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
            backgroundColor: AppColors.warningDark,
            content: Text('Image exceeds the 2 MB maximum size limit.'),
          ),
        );
      }
      return;
    }

    setState(() => _isUploadingImage = true);
    try {
      final url = await ref
          .read(notificationRepositoryProvider)
          .uploadNotificationImage(file.bytes!, file.name);
      if (mounted && url.isNotEmpty) {
        setState(() => _imageUrl = url);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Image upload failed: $e'),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isUploadingImage = false);
      }
    }
  }

  Future<void> _submit({required String overrideActionType}) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (overrideActionType == 'SCHEDULE' && _scheduledAt == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warningDark,
          content: Text('Please select a scheduled date and time.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final channelsOrdered = [
        if (_selectedChannels.contains('IN_APP')) 'IN_APP',
        if (_selectedChannels.contains('EMAIL')) 'EMAIL',
        if (_selectedChannels.contains('SMS')) 'SMS',
      ];
      final payload = <String, dynamic>{
        'title': _titleController.text.trim(),
        'message': _messageController.text.trim(),
        'category': _category,
        'audience': _audience,
        'channel': channelsOrdered.join(','),
        'actionType': overrideActionType,
        'targetRoute': _targetRouteController.text.trim().isEmpty
            ? null
            : _targetRouteController.text.trim(),
        'imageUrl': (_imageUrl != null && _imageUrl!.trim().isNotEmpty)
            ? _imageUrl!.trim()
            : null,
        if (_scheduledAt != null)
          'scheduledAt': _scheduledAt!.toUtc().toIso8601String(),
      };

      final repo = ref.read(notificationRepositoryProvider);
      if (_isEdit) {
        await repo.updateBroadcast(widget.broadcastId!, payload);
      } else {
        await repo.createBroadcast(payload);
      }

      ref.read(notificationFilterProvider.notifier).state =
          const NotificationFilterState(activeTab: NotificationTab.broadcasts);
      ref.invalidate(notificationOverviewProvider);
      ref.invalidate(broadcastsListProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.successDark,
            content: Text(
              overrideActionType == 'SEND_NOW'
                  ? 'Notification broadcast dispatched.'
                  : (overrideActionType == 'SCHEDULE'
                        ? 'Notification broadcast scheduled.'
                        : 'Notification saved as draft.'),
            ),
          ),
        );
        context.go('/admin/notifications');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Save failed: $e'),
          ),
        );
      }
    }
  }

  String _audienceDisplay(int customerCount) {
    switch (_audience) {
      case 'RECENT_BUYERS':
        return 'Recent Buyers';
      case 'VIP_CUSTOMERS':
        return 'Repeat / VIP Customers';
      case 'ADMIN_TEAM':
        return 'Admin Ops Team';
      default:
        return customerCount > 0
            ? 'All Customers (${_countFormat.format(customerCount)})'
            : 'All Customers';
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final overviewAsync = ref.watch(notificationOverviewProvider);
    final activeCustomers = overviewAsync.asData?.value.activeCustomerCount ?? 0;
    final isWide = MediaQuery.sizeOf(context).width >= 960;

    return AdminLayout(
      title: _isEdit ? 'Edit Notification' : 'Create Notification',
      subtitle:
          'Compose an announcement or operational broadcast, select target recipients, and preview how it appears before sending.',
      breadcrumbs: [
        'KKV Cotton',
        'Notifications',
        _isEdit ? 'Edit Notification' : 'Create Notification',
      ],
      backLabel: 'Back to Notification Management',
      onBack: () => context.go('/admin/notifications'),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: _isLoading
          ? const SizedBox(
              height: 300,
              child: Center(
                child: CircularProgressIndicator(color: AppColors.earthBrown),
              ),
            )
          : Form(
              key: _formKey,
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 3,
                          child: _buildFormCard(activeCustomers),
                        ),
                        const SizedBox(width: AppSpacing.lg),
                        Expanded(
                          flex: 2,
                          child: _buildPreviewCard(activeCustomers),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildFormCard(activeCustomers),
                        const SizedBox(height: AppSpacing.lg),
                        _buildPreviewCard(activeCustomers),
                      ],
                    ),
            ),
    );
  }

  Widget _buildFormCard(int activeCustomers) {
    final bodyLen = _messageController.text.length;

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
          AppTextField(
            label: 'Notification title',
            hint: 'e.g. Winter Organic Mulmul Restock',
            controller: _titleController,
            onChanged: (_) => setState(() {}),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Notification title is required'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 500;
              final audienceDropdown = AppFormDropdown<String>(
                label: 'Target audience',
                value: _audience,
                items: [
                  DropdownMenuItem(
                    value: 'ALL_CUSTOMERS',
                    child: Text(
                      activeCustomers > 0
                          ? 'All Customers (${_countFormat.format(activeCustomers)})'
                          : 'All Customers',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const DropdownMenuItem(
                    value: 'RECENT_BUYERS',
                    child: Text('Recent Buyers', overflow: TextOverflow.ellipsis),
                  ),
                  const DropdownMenuItem(
                    value: 'VIP_CUSTOMERS',
                    child: Text(
                      'Repeat / VIP Customers',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const DropdownMenuItem(
                    value: 'ADMIN_TEAM',
                    child: Text(
                      'Admin Ops Team',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                onChanged: (v) =>
                    setState(() => _audience = v ?? 'ALL_CUSTOMERS'),
              );
              final destinationField = AppTextField(
                label: 'Destination link (optional)',
                hint: '/collections/winter-mulmul or /products',
                controller: _targetRouteController,
              );

              if (twoCols) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: audienceDropdown),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: destinationField),
                  ],
                );
              }
              return Column(
                children: [
                  audienceDropdown,
                  const SizedBox(height: AppSpacing.md),
                  destinationField,
                ],
              );
            },
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Delivery channels',
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            children: [
              _DeliveryChannelChip(
                label: 'In-App Push',
                selected: _selectedChannels.contains('IN_APP'),
                onTap: () => _toggleChannel('IN_APP'),
              ),
              _DeliveryChannelChip(
                label: 'Email',
                selected: _selectedChannels.contains('EMAIL'),
                onTap: () => _toggleChannel('EMAIL'),
              ),
              _DeliveryChannelChip(
                label: 'SMS',
                selected: _selectedChannels.contains('SMS'),
                onTap: () => _toggleChannel('SMS'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Message body',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '$bodyLen / $_maxBodyLength chars',
                style: AppTypography.caption.copyWith(
                  color: bodyLen > _maxBodyLength
                      ? AppColors.errorDark
                      : AppColors.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: _messageController,
            maxLines: 4,
            maxLength: _maxBodyLength,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textPrimary,
            ),
            decoration: AppInputDecorations.form(
              hint:
                  'Share freshly woven organic drops, order updates, or farm-to-loom announcements...',
            ).copyWith(counterText: ''),
            onChanged: (_) => setState(() {}),
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Message body is required'
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Notification image (optional)',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_imageUrl != null && _imageUrl!.isNotEmpty)
                InkWell(
                  onTap: () => setState(() => _imageUrl = null),
                  borderRadius: AppSpacing.roundedSm,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Text(
                      'Remove image',
                      style: AppTypography.captionBold.copyWith(
                        color: AppColors.errorDark,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: _isUploadingImage ? null : _pickAndUploadImage,
                icon: _isUploadingImage
                    ? const SizedBox(
                        width: 15,
                        height: 15,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: AppColors.earthBrownDark,
                        ),
                      )
                    : const Icon(Icons.add_photo_alternate_outlined, size: 17),
                label: Text(
                  _isUploadingImage ? 'Uploading...' : 'Upload JPG or PNG',
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.deepCharcoal,
                  backgroundColor: AppColors.warmCream.withValues(alpha: 0.35),
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                  textStyle: AppTypography.labelMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Or pick:',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  for (final preset in _presetImages) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: InkWell(
                        onTap: () => setState(() => _imageUrl = preset),
                        borderRadius: AppSpacing.roundedSm,
                        child: Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            borderRadius: AppSpacing.roundedSm,
                            border: Border.all(
                              color: _imageUrl == preset
                                  ? AppColors.earthBrownDark
                                  : AppColors.border,
                              width: _imageUrl == preset ? 2 : 1,
                            ),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(5),
                            child: Image.asset(preset, fit: BoxFit.cover),
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          LayoutBuilder(
            builder: (context, constraints) {
              final twoCols = constraints.maxWidth >= 500;
              final scheduleDropdown = AppFormDropdown<String>(
                label: 'Schedule timing',
                value: _actionType,
                items: const [
                  DropdownMenuItem(
                    value: 'SEND_NOW',
                    child: Text('Send Immediately'),
                  ),
                  DropdownMenuItem(
                    value: 'SCHEDULE',
                    child: Text('Schedule for Later'),
                  ),
                ],
                onChanged: (v) => setState(() => _actionType = v ?? 'SEND_NOW'),
              );
              final categoryDropdown = AppFormDropdown<String>(
                label: 'Category',
                value: _category,
                items: const [
                  DropdownMenuItem(
                    value: 'OFFERS',
                    child: Text('Offers & Launches'),
                  ),
                  DropdownMenuItem(
                    value: 'ORDERS',
                    child: Text('Orders & Dispatch'),
                  ),
                  DropdownMenuItem(value: 'RESTOCK', child: Text('Restocks')),
                  DropdownMenuItem(
                    value: 'TRACEABILITY',
                    child: Text('Traceability'),
                  ),
                  DropdownMenuItem(value: 'GENERAL', child: Text('General')),
                ],
                onChanged: (v) => setState(() => _category = v ?? 'OFFERS'),
              );

              if (twoCols) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: scheduleDropdown),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(child: categoryDropdown),
                  ],
                );
              }
              return Column(
                children: [
                  scheduleDropdown,
                  const SizedBox(height: AppSpacing.md),
                  categoryDropdown,
                ],
              );
            },
          ),
          if (_actionType == 'SCHEDULE') ...[
            const SizedBox(height: AppSpacing.md),
            Text(
              'Scheduled Date & Time *',
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 6),
            InkWell(
              onTap: _pickScheduleDateTime,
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
                    const Icon(
                      Icons.event_outlined,
                      size: 18,
                      color: AppColors.textSecondary,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _scheduledAt != null
                            ? DateFormat(
                                'dd MMM yyyy, hh:mm a',
                              ).format(_scheduledAt!)
                            : 'Select date and time...',
                        style: AppTypography.bodyMedium.copyWith(
                          color: _scheduledAt != null
                              ? AppColors.textPrimary
                              : AppColors.textTertiary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: AppSpacing.md),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            runSpacing: AppSpacing.sm,
            spacing: AppSpacing.sm,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppButton(
                text: 'Save as Draft',
                variant: AppButtonVariant.outline,
                onPressed: _isSaving
                    ? null
                    : () => _submit(overrideActionType: 'DRAFT'),
              ),
              AppButton(
                text: _actionType == 'SCHEDULE'
                    ? 'Schedule Broadcast'
                    : 'Send Notification',
                icon: _actionType == 'SCHEDULE'
                    ? Icons.schedule_send_outlined
                    : Icons.send_outlined,
                isLoading: _isSaving,
                onPressed: _isSaving
                    ? null
                    : () => _submit(overrideActionType: _actionType),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewCard(int activeCustomers) {
    final previewTitle = _titleController.text.trim().isNotEmpty
        ? _titleController.text.trim()
        : 'Winter Organic Mulmul Restock';
    final previewMessage = _messageController.text.trim().isNotEmpty
        ? _messageController.text.trim()
        : 'Freshly woven 300TC organic mulmul bedspreads from Lot 204 are now back in stock. Explore the full farm-to-loom passport.';
    final audienceText = _audienceDisplay(activeCustomers);

    return Container(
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
          Row(
            children: [
              Expanded(
                child: Text(
                  'Storefront Tray Preview',
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepCharcoal,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: AppSpacing.roundedFull,
                ),
                child: Text(
                  audienceText,
                  style: AppTypography.captionBold.copyWith(
                    color: AppColors.earthBrownDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.warmCream.withValues(alpha: 0.48),
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppBrandLogo(
                  size: 38,
                  borderRadius: AppSpacing.roundedMd,
                  showBorder: true,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        previewTitle,
                        style: AppTypography.titleSmall.copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        previewMessage,
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Just now · KKV Cotton',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textTertiary,
                        ),
                      ),
                      if (_imageUrl != null && _imageUrl!.trim().isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.sm),
                        ClipRRect(
                          borderRadius: AppSpacing.roundedMd,
                          child: _imageUrl!.startsWith('assets/')
                              ? Image.asset(
                                  _imageUrl!,
                                  height: 150,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                )
                              : Image.network(
                                  _imageUrl!,
                                  height: 150,
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => Container(
                                    height: 90,
                                    color: AppColors.warmCream,
                                    alignment: Alignment.center,
                                    child: const Icon(
                                      Icons.broken_image_outlined,
                                      color: AppColors.textTertiary,
                                    ),
                                  ),
                                ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Dispatch checklist',
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Unsubscribed customers are automatically excluded from promotional broadcasts. Transactional order alerts remain unaffected.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _DeliveryChannelChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _DeliveryChannelChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedMd,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.warmCream.withValues(alpha: 0.45)
              : AppColors.surface,
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(
            color: selected ? AppColors.earthBrownDark : AppColors.border,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              selected
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked_outlined,
              size: 16,
              color: selected ? AppColors.earthBrownDark : AppColors.textDisabled,
            ),
            const SizedBox(width: 8),
            Text(
              label,
              style: AppTypography.labelMedium.copyWith(
                color: AppColors.deepCharcoal,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
