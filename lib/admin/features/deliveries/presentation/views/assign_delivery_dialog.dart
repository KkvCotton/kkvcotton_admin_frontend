import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/data/models/delivery_model.dart';

class AssignDeliveryDialog extends StatefulWidget {
  final DeliveryModel delivery;
  final List<DeliveryPersonModel> personnelList;
  final Future<void> Function(int personnelId, DateTime? expectedDate) onAssign;

  const AssignDeliveryDialog({
    super.key,
    required this.delivery,
    required this.personnelList,
    required this.onAssign,
  });

  static Future<bool?> show(
    BuildContext context, {
    required DeliveryModel delivery,
    required List<DeliveryPersonModel> personnelList,
    required Future<void> Function(int personnelId, DateTime? expectedDate) onAssign,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AssignDeliveryDialog(
        delivery: delivery,
        personnelList: personnelList,
        onAssign: onAssign,
      ),
    );
  }

  @override
  State<AssignDeliveryDialog> createState() => _AssignDeliveryDialogState();
}

class _AssignDeliveryDialogState extends State<AssignDeliveryDialog> {
  int? _selectedPersonnelId;
  DateTime? _expectedDate;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedPersonnelId = widget.delivery.deliveryPersonId ??
        (widget.personnelList.isNotEmpty ? widget.personnelList.first.id : null);
    _expectedDate = widget.delivery.expectedDeliveryDate ?? DateTime.now().add(const Duration(days: 3));
  }

  Future<void> _handleSubmit() async {
    if (_selectedPersonnelId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a delivery executive')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await widget.onAssign(_selectedPersonnelId!, _expectedDate);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.error, content: Text('Assignment failed: $e')),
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
      child: Container(
        width: 440,
        padding: const EdgeInsets.all(AppSpacing.xl),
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
                  child: const Icon(Icons.local_shipping_outlined, color: AppColors.earthBrown, size: 22),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text('Assign Delivery Personnel', style: AppTypography.headlineSmall),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Order ${widget.delivery.orderNumber ?? "ORD-${widget.delivery.orderId}"} • Tracking: ${widget.delivery.trackingNumber}',
              style: AppTypography.bodySmall,
            ),
            const SizedBox(height: AppSpacing.lg),

            AppFormDropdown<int>(
              label: 'Delivery Executive *',
              hint: 'Select Delivery Executive',
              value: _selectedPersonnelId,
              items: [
                for (final p in widget.personnelList)
                  DropdownMenuItem(
                    value: p.id,
                    child: Text(
                      '${p.fullName} (${p.phoneNumber})',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
              ],
              onChanged: (val) => setState(() => _selectedPersonnelId = val),
            ),
            const SizedBox(height: AppSpacing.md),

            Text('Expected Delivery Date', style: AppTypography.labelMedium),
            const SizedBox(height: 6),
            OutlinedButton.icon(
              icon: const Icon(Icons.calendar_today, size: 18),
              label: Text(
                _expectedDate != null
                    ? DateFormatter.formatDate(_expectedDate)
                    : 'Select Expected Date',
              ),
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _expectedDate ?? DateTime.now().add(const Duration(days: 3)),
                  firstDate: DateTime.now(),
                  lastDate: DateTime.now().add(const Duration(days: 60)),
                );
                if (picked != null) setState(() => _expectedDate = picked);
              },
            ),
            const SizedBox(height: AppSpacing.xl),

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
                  text: 'Confirm Assignment',
                  isLoading: _isLoading,
                  onPressed: _handleSubmit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
