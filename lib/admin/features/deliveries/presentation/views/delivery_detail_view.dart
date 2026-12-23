import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/data/models/delivery_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/presentation/providers/delivery_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dialog.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class DeliveryDetailView extends ConsumerStatefulWidget {
  final int deliveryId;

  const DeliveryDetailView({super.key, required this.deliveryId});

  @override
  ConsumerState<DeliveryDetailView> createState() => _DeliveryDetailViewState();
}

class _DeliveryDetailViewState extends ConsumerState<DeliveryDetailView> {
  bool _isUpdating = false;
  static final DateFormat _timelineDateFormat = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _etaDateFormat = DateFormat('dd MMM yyyy');

  Future<void> _updateStatus(
    String status, {
    String? notes,
    String? failureReason,
    String? proofOfDeliveryUrl,
  }) async {
    setState(() => _isUpdating = true);
    try {
      final repo = ref.read(deliveryRepositoryProvider);
      await repo.updateDeliveryStatus(
        widget.deliveryId,
        newStatus: status,
        locationNotes: notes,
        failureReason: failureReason,
        proofOfDeliveryUrl: proofOfDeliveryUrl,
      );
      ref.invalidate(deliveryDetailProvider(widget.deliveryId));
      ref.invalidate(deliveriesListProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Shipment status updated to ${_formatStatusLabel(status)}'),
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
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _openReassignDialog(DeliveryModel delivery) async {
    List<DeliveryPersonModel> personnel;
    try {
      personnel = await ref.read(deliveryRepositoryProvider).getAllDeliveryPersonnel();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to load couriers: $e'),
          ),
        );
      }
      return;
    }

    if (!mounted) return;
    if (personnel.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No active couriers available for assignment.')),
      );
      return;
    }

    int? selectedId = delivery.deliveryPersonId ?? personnel.first.id;
    if (!personnel.any((p) => p.id == selectedId)) {
      selectedId = personnel.first.id;
    }
    final notesController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => Dialog(
          backgroundColor: AppColors.surface,
          shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedLg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    delivery.deliveryPersonId != null
                        ? 'Reassign Courier'
                        : 'Assign Courier',
                    style: AppTypography.headlineSmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Select an active delivery executive for Shipment #DEL-${delivery.id}.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppFormDropdown<int>(
                    label: 'Courier / Delivery Executive *',
                    value: selectedId,
                    items: personnel
                        .map(
                          (p) => DropdownMenuItem<int>(
                            value: p.id,
                            child: Text('${p.fullName} (${p.phoneNumber})'),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setDialogState(() => selectedId = val),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Handover Notes (Optional)',
                    hint: 'e.g. Reassigned for South zone express dispatch',
                    controller: notesController,
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.deepCharcoal,
                          side: const BorderSide(color: AppColors.border),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppSpacing.roundedMd,
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ElevatedButton(
                        onPressed: selectedId == null
                            ? null
                            : () => Navigator.of(dialogCtx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.earthBrownDark,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppSpacing.roundedMd,
                          ),
                        ),
                        child: const Text('Confirm'),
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

    if (confirmed == true && selectedId != null && mounted) {
      setState(() => _isUpdating = true);
      try {
        await ref.read(deliveryRepositoryProvider).reassignDelivery(
              widget.deliveryId,
              deliveryPersonId: selectedId!,
              notes: notesController.text.trim(),
            );
        ref.invalidate(deliveryDetailProvider(widget.deliveryId));
        ref.invalidate(deliveriesListProvider);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.success,
              content: Text('Courier reassigned successfully'),
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.error,
              content: Text('Failed to reassign courier: $e'),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isUpdating = false);
      }
    }
    notesController.dispose();
  }

  Future<void> _openMarkDeliveredDialog(DeliveryModel delivery) async {
    final notesController = TextEditingController(
      text: 'Delivered to recipient and verified',
    );
    String? uploadedPodUrl = delivery.proofOfDeliveryUrl;
    bool isUploadingPod = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (dialogCtx, setDialogState) => Dialog(
          backgroundColor: AppColors.surface,
          shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedLg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Mark Shipment as Delivered',
                    style: AppTypography.headlineSmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Confirm handover for Shipment #DEL-${delivery.id} and optionally attach a Proof of Delivery photo.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Delivery Handover Notes',
                    hint: 'Package handed to recipient...',
                    controller: notesController,
                    maxLines: 2,
                  ),
                  const SizedBox(height: AppSpacing.md),
                  OutlinedButton.icon(
                    onPressed: isUploadingPod
                        ? null
                        : () async {
                            final result = await FilePicker.platform.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
                              withData: true,
                            );
                            if (result == null ||
                                result.files.single.bytes == null) {
                              return;
                            }
                            setDialogState(() => isUploadingPod = true);
                            try {
                              final url = await ref
                                  .read(deliveryRepositoryProvider)
                                  .uploadProofOfDelivery(
                                    result.files.single.bytes!,
                                    result.files.single.name,
                                  );
                              setDialogState(() => uploadedPodUrl = url);
                            } catch (e) {
                              if (dialogCtx.mounted) {
                                ScaffoldMessenger.of(dialogCtx).showSnackBar(
                                  SnackBar(
                                    backgroundColor: AppColors.error,
                                    content: Text('POD upload failed: $e'),
                                  ),
                                );
                              }
                            } finally {
                              if (dialogCtx.mounted) {
                                setDialogState(() => isUploadingPod = false);
                              }
                            }
                          },
                    icon: isUploadingPod
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.cloud_upload_outlined, size: 17),
                    label: Text(
                      uploadedPodUrl != null && uploadedPodUrl!.isNotEmpty
                          ? 'Replace POD Photo (Attached)'
                          : 'Upload Proof of Delivery Photo (Optional)',
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.deepCharcoal,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: () => Navigator.of(dialogCtx).pop(false),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.deepCharcoal,
                          side: const BorderSide(color: AppColors.border),
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppSpacing.roundedMd,
                          ),
                        ),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      ElevatedButton(
                        onPressed: isUploadingPod
                            ? null
                            : () => Navigator.of(dialogCtx).pop(true),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.earthBrownDark,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: const RoundedRectangleBorder(
                            borderRadius: AppSpacing.roundedMd,
                          ),
                        ),
                        child: const Text('Confirm Delivered'),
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

    if (confirmed == true && mounted) {
      await _updateStatus(
        'DELIVERED',
        notes: notesController.text.trim().isNotEmpty
            ? notesController.text.trim()
            : 'Delivered to recipient',
        proofOfDeliveryUrl: uploadedPodUrl,
      );
    }
    notesController.dispose();
  }

  Future<void> _openReportFailedDialog(DeliveryModel delivery) async {
    final reasonController = TextEditingController();
    final confirmed = await AppConfirmationDialog.show(
      context,
      title: 'Report Failed Attempt',
      message:
          'Provide a clear reason why Shipment #DEL-${delivery.id} could not be delivered.',
      confirmLabel: 'Report Failure',
      isDestructive: true,
      contentExtra: AppTextField(
        label: 'Failure Reason *',
        hint: 'e.g. Recipient unavailable, incorrect address, customer refused...',
        controller: reasonController,
        maxLines: 2,
      ),
    );

    if (confirmed == true && mounted) {
      final reason = reasonController.text.trim();
      if (reason.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.warning,
            content: Text('Please enter a failure reason before submitting.'),
          ),
        );
      } else {
        await _updateStatus(
          'FAILED',
          notes: 'Delivery attempt failed: $reason',
          failureReason: reason,
        );
      }
    }
    reasonController.dispose();
  }

  String _formatStatusLabel(String status) {
    switch (status.toUpperCase()) {
      case 'ASSIGNED':
        return 'Delivery Assigned';
      case 'PICKED_UP':
        return 'Picked Up from Warehouse';
      case 'IN_TRANSIT':
        return 'In Transit';
      case 'OUT_FOR_DELIVERY':
        return 'Out for Delivery';
      case 'DELIVERED':
        return 'Delivered';
      case 'FAILED':
        return 'Failed Attempt';
      case 'RETURNED':
        return 'Returned to Origin';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final deliveryAsync = ref.watch(deliveryDetailProvider(widget.deliveryId));

    return deliveryAsync.when(
      loading: () => AdminLayout(
        title: 'Shipment #DEL-${widget.deliveryId}',
        breadcrumbs: ['KKV Cotton', 'Logistics', 'Deliveries', '#${widget.deliveryId}'],
        backLabel: 'Back to Deliveries',
        onBack: () => context.go('/admin/deliveries'),
        adminName: authState.admin?.fullName ?? 'Administrator',
        adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
        isSuperAdmin: authState.isSuperAdmin,
        onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
        child: const LoadingIndicator(message: 'Loading shipment details...'),
      ),
      error: (err, _) => AdminLayout(
        title: 'Shipment #DEL-${widget.deliveryId}',
        breadcrumbs: ['KKV Cotton', 'Logistics', 'Deliveries', '#${widget.deliveryId}'],
        backLabel: 'Back to Deliveries',
        onBack: () => context.go('/admin/deliveries'),
        adminName: authState.admin?.fullName ?? 'Administrator',
        adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
        isSuperAdmin: authState.isSuperAdmin,
        onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
        child: ErrorStateView(
          error: err,
          onRetry: () => ref.invalidate(deliveryDetailProvider(widget.deliveryId)),
        ),
      ),
      data: (delivery) {
        final orderRef = delivery.orderNumber ?? 'ORD-${delivery.orderId}';
        return AdminLayout(
          title: 'Shipment #DEL-${delivery.id}',
          subtitle:
              'Linked to Order #$orderRef · Tracking ${delivery.trackingNumber}.',
          breadcrumbs: [
            'KKV Cotton',
            'Logistics',
            'Deliveries',
            '#DEL-${delivery.id}',
          ],
          backLabel: 'Back to Deliveries',
          onBack: () => context.go('/admin/deliveries'),
          topRightLabel: 'Tracking: ${delivery.trackingNumber}',
          primaryAction: _buildStatusPill(delivery.status),
          adminName: authState.admin?.fullName ?? 'Administrator',
          adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
          isSuperAdmin: authState.isSuperAdmin,
          onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isWide = constraints.maxWidth >= 900;

              final leftPane = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildTransitTimelineCard(delivery),
                  const SizedBox(height: AppSpacing.md),
                  LayoutBuilder(
                    builder: (context, innerConstraints) {
                      final sideBySide = innerConstraints.maxWidth >= 560;
                      if (sideBySide) {
                        return IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _buildRecipientCard(delivery)),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(child: _buildPodCard(delivery)),
                            ],
                          ),
                        );
                      }
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildRecipientCard(delivery),
                          const SizedBox(height: AppSpacing.md),
                          _buildPodCard(delivery),
                        ],
                      );
                    },
                  ),
                ],
              );

              final rightPane = Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildAssignedCourierCard(delivery),
                  const SizedBox(height: AppSpacing.md),
                  _buildDeliveryActionsCard(delivery),
                ],
              );

              if (isWide) {
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 2, child: leftPane),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(flex: 1, child: rightPane),
                  ],
                );
              }

              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  leftPane,
                  const SizedBox(height: AppSpacing.md),
                  rightPane,
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildCardShell({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: child,
    );
  }

  Widget _buildStatusPill(String status) {
    switch (status.toUpperCase()) {
      case 'DELIVERED':
        return const _DeliveryPill(
          label: 'Delivered',
          bgColor: AppColors.successLight,
          textColor: AppColors.success,
        );
      case 'OUT_FOR_DELIVERY':
        return const _DeliveryPill(
          label: 'Out for Delivery',
          bgColor: AppColors.warningLight,
          textColor: AppColors.warningDark,
        );
      case 'FAILED':
      case 'RETURNED':
        return _DeliveryPill(
          label: _formatStatusLabel(status),
          bgColor: AppColors.errorLight,
          textColor: AppColors.error,
        );
      default:
        return _DeliveryPill(
          label: _formatStatusLabel(status),
          bgColor: AppColors.warmCream,
          textColor: AppColors.earthBrownDark,
        );
    }
  }

  Widget _buildTransitTimelineCard(DeliveryModel delivery) {
    final sortedTimeline = [...delivery.timeline]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

    final String rightMetaText;
    if (delivery.actualDeliveryDate != null) {
      rightMetaText =
          'Delivered: ${_timelineDateFormat.format(delivery.actualDeliveryDate!.toLocal())}';
    } else if (delivery.expectedDeliveryDate != null) {
      rightMetaText =
          'ETA: ${_etaDateFormat.format(delivery.expectedDeliveryDate!.toLocal())}';
    } else {
      rightMetaText = 'Dispatched: ${_etaDateFormat.format(delivery.createdAt.toLocal())}';
    }

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Transit Timeline',
                style: AppTypography.headlineSmall.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
              ),
              Text(
                rightMetaText,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (sortedTimeline.isEmpty)
            Text(
              'No transit updates recorded yet.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
              ),
            )
          else
            Container(
              padding: const EdgeInsets.only(left: 18),
              decoration: const BoxDecoration(
                border: Border(
                  left: BorderSide(color: AppColors.border, width: 1.5),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (int i = 0; i < sortedTimeline.length; i++)
                    Padding(
                      padding: EdgeInsets.only(
                        bottom: i == sortedTimeline.length - 1 ? 0 : 18,
                      ),
                      child: _buildTimelineMilestone(
                        item: sortedTimeline[i],
                        isLatest: i == 0,
                        deliveryStatus: delivery.status,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTimelineMilestone({
    required DeliveryStatusHistoryModel item,
    required bool isLatest,
    required String deliveryStatus,
  }) {
    final upper = item.newStatus.toUpperCase();
    final Color pillBg;
    final Color pillFg;

    if (upper == 'FAILED' || upper == 'RETURNED') {
      pillBg = AppColors.errorLight;
      pillFg = AppColors.error;
    } else if (isLatest && deliveryStatus.toUpperCase() != 'DELIVERED') {
      pillBg = AppColors.warningLight;
      pillFg = AppColors.warningDark;
    } else {
      pillBg = AppColors.successLight;
      pillFg = AppColors.success;
    }

    final noteText = (item.locationNotes != null && item.locationNotes!.trim().isNotEmpty)
        ? item.locationNotes!.trim()
        : 'Updated by ${item.updatedBy ?? 'Operations'}';

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _formatStatusLabel(item.newStatus),
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w600,
                  color: AppColors.deepCharcoal,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                noteText,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _DeliveryPill(
          label: _timelineDateFormat.format(item.createdAt.toLocal()),
          bgColor: pillBg,
          textColor: pillFg,
        ),
      ],
    );
  }

  Widget _buildRecipientCard(DeliveryModel delivery) {
    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Recipient Details',
            style: AppTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 14),
          Text(
            (delivery.customerName != null && delivery.customerName!.trim().isNotEmpty)
                ? delivery.customerName!.trim()
                : 'Customer #${delivery.orderId}',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            (delivery.customerPhone != null && delivery.customerPhone!.trim().isNotEmpty)
                ? delivery.customerPhone!.trim()
                : 'No phone number recorded',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            (delivery.shippingAddress != null && delivery.shippingAddress!.trim().isNotEmpty)
                ? delivery.shippingAddress!.trim()
                : 'Shipping address synced with Order #${delivery.orderNumber ?? delivery.orderId}.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPodCard(DeliveryModel delivery) {
    final hasPodUrl =
        delivery.proofOfDeliveryUrl != null && delivery.proofOfDeliveryUrl!.trim().isNotEmpty;
    final isDelivered = delivery.status.toUpperCase() == 'DELIVERED';
    final isFailed = delivery.status.toUpperCase() == 'FAILED';

    final String podStatusText;
    if (hasPodUrl) {
      podStatusText = 'Verified & Uploaded';
    } else if (isDelivered) {
      podStatusText = 'Completed';
    } else if (isFailed) {
      podStatusText = 'Attempt Failed';
    } else {
      podStatusText = 'Pending Handover';
    }

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Proof of Delivery (POD)',
            style: AppTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.warmCream.withValues(alpha: 0.7),
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'POD Status',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                Text(
                  podStatusText,
                  style: AppTypography.titleLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepCharcoal,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (hasPodUrl)
            ClipRRect(
              borderRadius: AppSpacing.roundedMd,
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Image.network(
                  AppConfig.resolveMediaUrl(delivery.proofOfDeliveryUrl!),
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Center(
                    child: Text(
                      'POD attached: ${delivery.proofOfDeliveryUrl}',
                      style: AppTypography.caption,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            )
          else if (isFailed &&
              delivery.failureReason != null &&
              delivery.failureReason!.trim().isNotEmpty)
            Text(
              'Reason: ${delivery.failureReason}',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.error,
                height: 1.45,
              ),
            )
          else
            Text(
              'Courier photo and recipient signature will sync automatically upon delivery completion.',
              style: AppTypography.bodySmall.copyWith(
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAssignedCourierCard(DeliveryModel delivery) {
    final courierName =
        (delivery.deliveryPersonName != null && delivery.deliveryPersonName!.trim().isNotEmpty)
            ? delivery.deliveryPersonName!.trim()
            : 'Unassigned';
    final initials = _extractInitials(courierName);
    final isDelivered = delivery.status.toUpperCase() == 'DELIVERED';

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Assigned Courier',
            style: AppTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.warmCream,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    initials,
                    style: AppTypography.titleLarge.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      courierName,
                      style: AppTypography.titleLarge.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.deepCharcoal,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      (delivery.deliveryPersonPhone != null &&
                              delivery.deliveryPersonPhone!.trim().isNotEmpty)
                          ? delivery.deliveryPersonPhone!.trim()
                          : 'No contact phone',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          OutlinedButton(
            onPressed: (_isUpdating || isDelivered)
                ? null
                : () => _openReassignDialog(delivery),
            style: OutlinedButton.styleFrom(
              backgroundColor: AppColors.surface,
              foregroundColor: AppColors.deepCharcoal,
              side: const BorderSide(color: AppColors.border),
              padding: const EdgeInsets.symmetric(vertical: 14),
              textStyle: AppTypography.labelMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: AppColors.deepCharcoal,
              ),
              shape: const RoundedRectangleBorder(
                borderRadius: AppSpacing.roundedMd,
              ),
            ),
            child: Text(
              delivery.deliveryPersonId != null
                  ? 'Reassign Courier'
                  : 'Assign Courier',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeliveryActionsCard(DeliveryModel delivery) {
    final status = delivery.status.toUpperCase();
    final isDelivered = status == 'DELIVERED';
    final isFailed = status == 'FAILED' || status == 'RETURNED';

    return _buildCardShell(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Delivery Actions',
            style: AppTypography.headlineSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 16),
          if (!isDelivered && !isFailed) ...[
            if (status == 'ASSIGNED') ...[
              ElevatedButton(
                onPressed: _isUpdating
                    ? null
                    : () => _updateStatus(
                          'PICKED_UP',
                          notes: 'Picked up from warehouse for dispatch',
                        ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.earthBrownDark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: AppTypography.labelMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
                child: const Text('Mark as Picked Up'),
              ),
              const SizedBox(height: 10),
              OutlinedButton(
                onPressed: _isUpdating
                    ? null
                    : () => _updateStatus(
                          'OUT_FOR_DELIVERY',
                          notes: 'Dispatched with courier for last-mile delivery',
                        ),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.deepCharcoal,
                  side: const BorderSide(color: AppColors.border),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: AppTypography.labelMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
                child: const Text('Mark Out for Delivery'),
              ),
            ] else ...[
              if (status != 'OUT_FOR_DELIVERY') ...[
                OutlinedButton(
                  onPressed: _isUpdating
                      ? null
                      : () => _updateStatus(
                            'OUT_FOR_DELIVERY',
                            notes: 'Dispatched with courier for last-mile delivery',
                          ),
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.deepCharcoal,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    textStyle: AppTypography.labelMedium.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppSpacing.roundedMd,
                    ),
                  ),
                  child: const Text('Mark Out for Delivery'),
                ),
                const SizedBox(height: 10),
              ],
              ElevatedButton(
                onPressed:
                    _isUpdating ? null : () => _openMarkDeliveredDialog(delivery),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.earthBrownDark,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  textStyle: AppTypography.labelMedium.copyWith(
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
                child: const Text('Mark as Delivered'),
              ),
            ],
            const SizedBox(height: 10),
            ElevatedButton(
              onPressed:
                  _isUpdating ? null : () => _openReportFailedDialog(delivery),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.roundedMd,
                ),
              ),
              child: const Text('Report Failed Attempt'),
            ),
          ] else if (isDelivered) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.successLight,
                borderRadius: AppSpacing.roundedMd,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 18,
                    color: AppColors.success,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Shipment delivered to recipient.',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.success,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ] else ...[
            ElevatedButton(
              onPressed: _isUpdating
                  ? null
                  : () => _updateStatus(
                        'OUT_FOR_DELIVERY',
                        notes: 'Re-dispatched after previous failed attempt',
                      ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.earthBrownDark,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 14),
                textStyle: AppTypography.labelMedium.copyWith(
                  fontWeight: FontWeight.w600,
                  color: Colors.white,
                ),
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.roundedMd,
                ),
              ),
              child: const Text('Re-Dispatch (Out for Delivery)'),
            ),
          ],
        ],
      ),
    );
  }

  String _extractInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty || name == 'Unassigned') return '?';
    if (parts.length == 1) return parts.first[0].toUpperCase();
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }
}

class _DeliveryPill extends StatelessWidget {
  final String label;
  final Color bgColor;
  final Color textColor;

  const _DeliveryPill({
    required this.label,
    required this.bgColor,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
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
}
