import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/features/deliveries/presentation/providers/delivery_provider.dart';

class DeliveryDetailView extends ConsumerStatefulWidget {
  final int deliveryId;

  const DeliveryDetailView({super.key, required this.deliveryId});

  @override
  ConsumerState<DeliveryDetailView> createState() => _DeliveryDetailViewState();
}

class _DeliveryDetailViewState extends ConsumerState<DeliveryDetailView> {
  bool _isUpdating = false;

  Future<void> _updateStatus(String status, {String? notes, String? failureReason}) async {
    setState(() => _isUpdating = true);
    try {
      final repo = ref.read(deliveryRepositoryProvider);
      await repo.updateDeliveryStatus(
        widget.deliveryId,
        newStatus: status,
        locationNotes: notes,
        failureReason: failureReason,
      );
      ref.invalidate(deliveryDetailProvider(widget.deliveryId));
      ref.invalidate(deliveriesListProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.error, content: Text('Failed to update status: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final deliveryAsync = ref.watch(deliveryDetailProvider(widget.deliveryId));

    return AdminLayout(
      title: 'Consignment Tracking Details',
      subtitle: 'Real-time logistics location updates, driver assignment, and proof-of-delivery receipts',
      breadcrumbs: ['KKV Cotton', 'Logistics', 'Deliveries', '#${widget.deliveryId}'],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: deliveryAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading delivery records...'),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(deliveryDetailProvider(widget.deliveryId)),
        ),
        data: (delivery) {
          final isDelivered = delivery.status == 'DELIVERED';
          final isFailed = delivery.status == 'FAILED' || delivery.status == 'RETURNED';

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Action Row
              Row(
                children: [
                  AppButton(
                    text: 'Back to Deliveries',
                    icon: Icons.arrow_back,
                    variant: AppButtonVariant.outline,
                    onPressed: () => context.go('/deliveries'),
                  ),
                  const Spacer(),
                  if (!isDelivered && !isFailed) ...[
                    AppButton(
                      text: 'Mark Out for Delivery',
                      variant: AppButtonVariant.secondary,
                      isLoading: _isUpdating,
                      onPressed: () => _updateStatus('OUT_FOR_DELIVERY', notes: 'Dispatched with executive on route'),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    AppButton(
                      text: 'Confirm Delivered',
                      icon: Icons.check,
                      isLoading: _isUpdating,
                      onPressed: () => _updateStatus('DELIVERED', notes: 'Package handed to recipient'),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: AppSpacing.lg),

              // Overview Header Card
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.xl),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(AppSpacing.md),
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: AppSpacing.roundedMd,
                        ),
                        child: const Icon(Icons.local_shipping_outlined, color: AppColors.earthBrown, size: 28),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text('AWB: ${delivery.trackingNumber}', style: AppTypography.headlineMedium),
                                const SizedBox(width: AppSpacing.md),
                                AppStatusBadge(status: delivery.status),
                              ],
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Linked Order: ${delivery.orderNumber ?? "ORD-${delivery.orderId}"} • Expected: ${DateFormatter.formatDate(delivery.expectedDeliveryDate)}',
                              style: AppTypography.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppSpacing.lg),

              // Details & Personnel Card
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.xl),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Consignment & Delivery Details', style: AppTypography.headlineSmall),
                            const SizedBox(height: AppSpacing.md),
                            _buildInfoTile('Tracking Number (AWB)', delivery.trackingNumber),
                            _buildInfoTile('Order Number', delivery.orderNumber ?? 'ORD-${delivery.orderId}'),
                            _buildInfoTile('Recipient Name', delivery.customerName ?? 'Customer #${delivery.orderId}'),
                            _buildInfoTile('Recipient Mobile', delivery.customerPhone ?? '—'),
                            _buildInfoTile('Destination Address', delivery.shippingAddress ?? 'Standard Store Address'),
                            _buildInfoTile('Pickup Date', DateFormatter.formatDateTime(delivery.pickupDate)),
                            _buildInfoTile('Actual Delivery Date', DateFormatter.formatDateTime(delivery.actualDeliveryDate)),
                            if (delivery.failureReason != null) ...[
                              const Divider(height: 16),
                              _buildInfoTile('Failure Reason', delivery.failureReason!, isError: true),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      children: [
                        // Executive Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Assigned Delivery Executive', style: AppTypography.headlineSmall),
                                const SizedBox(height: AppSpacing.md),
                                if (delivery.deliveryPersonName != null) ...[
                                  Text(
                                    delivery.deliveryPersonName!,
                                    style: AppTypography.titleLarge.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  const SizedBox(height: 4),
                                  Text('Mobile: ${delivery.deliveryPersonPhone ?? "—"}', style: AppTypography.bodySmall),
                                ] else
                                  const Text('No delivery executive currently assigned.'),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        // Timeline Card
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xl),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Delivery Journey Timeline', style: AppTypography.headlineSmall),
                                const SizedBox(height: AppSpacing.md),
                                if (delivery.timeline.isEmpty)
                                  const Text('No journey events recorded yet.')
                                else
                                  ListView.separated(
                                    shrinkWrap: true,
                                    physics: const NeverScrollableScrollPhysics(),
                                    itemCount: delivery.timeline.length,
                                    separatorBuilder: (_, _) => const SizedBox(height: 12),
                                    itemBuilder: (ctx, index) {
                                      final item = delivery.timeline[index];
                                      return Row(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Container(
                                            width: 10,
                                            height: 10,
                                            margin: const EdgeInsets.only(top: 4),
                                            decoration: const BoxDecoration(
                                              color: AppColors.earthBrown,
                                              shape: BoxShape.circle,
                                            ),
                                          ),
                                          const SizedBox(width: AppSpacing.sm),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment: CrossAxisAlignment.start,
                                              children: [
                                                Text(item.newStatus, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                                Text(DateFormatter.formatDateTime(item.createdAt), style: AppTypography.bodySmall),
                                                if (item.locationNotes != null)
                                                  Text(item.locationNotes!, style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic)),
                                              ],
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoTile(String label, String value, {bool isError = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary)),
          Flexible(
            child: SelectableText(
              value,
              textAlign: TextAlign.right,
              style: AppTypography.bodyMedium.copyWith(
                fontWeight: FontWeight.w600,
                color: isError ? AppColors.error : AppColors.deepCharcoal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
