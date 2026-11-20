import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_data_table.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/data/models/delivery_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/deliveries/presentation/providers/delivery_provider.dart';
import 'assign_delivery_dialog.dart';

class DeliveriesView extends ConsumerWidget {
  const DeliveriesView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final deliveriesAsync = ref.watch(deliveriesListProvider);
    final filter = ref.watch(deliveryFilterProvider);
    final personnelAsync = ref.watch(deliveryPersonnelListProvider);

    return AdminLayout(
      title: 'Delivery Management & Logistics',
      subtitle: 'Dispatch dispatches, track consignment courier tracking, and record proof-of-delivery receipts',
      breadcrumbs: const ['KKV Cotton', 'Logistics', 'Deliveries'],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: deliveriesAsync.when(
        loading: () => AppDataTable<DeliveryModel>(
          columnWidths: const {
            0: IntrinsicColumnWidth(),
            1: IntrinsicColumnWidth(),
            2: FlexColumnWidth(2.5),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: const [],
          isLoading: true,
          tableTitle: 'Shipment Deliveries',
        ),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(deliveriesListProvider),
        ),
        data: (pagedData) => AppDataTable<DeliveryModel>(
          tableTitle: 'Shipment Deliveries',
          searchWidget: AppSearchField(
            hint: 'Search by tracking # or order #...',
            initialValue: filter.search,
            width: 280,
            onSearch: (val) {
              ref.read(deliveryFilterProvider.notifier).state = filter.copyWith(search: val, page: 0);
            },
          ),
          filterWidget: AppDropdown<String?>(
            value: filter.status,
            hint: 'All Delivery Statuses',
            items: const [
              DropdownMenuItem(value: null, child: Text('All Delivery Statuses')),
              DropdownMenuItem(value: 'ASSIGNED', child: Text('Assigned')),
              DropdownMenuItem(value: 'ACCEPTED', child: Text('Accepted')),
              DropdownMenuItem(value: 'PICKUP_PENDING', child: Text('Pickup Pending')),
              DropdownMenuItem(value: 'PICKED_UP', child: Text('Picked Up')),
              DropdownMenuItem(value: 'IN_TRANSIT', child: Text('In Transit')),
              DropdownMenuItem(value: 'OUT_FOR_DELIVERY', child: Text('Out for Delivery')),
              DropdownMenuItem(value: 'DELIVERED', child: Text('Delivered')),
              DropdownMenuItem(value: 'FAILED', child: Text('Failed')),
              DropdownMenuItem(value: 'RETURNED', child: Text('Returned')),
            ],
            onChanged: (val) {
              ref.read(deliveryFilterProvider.notifier).state = filter.copyWith(status: val, page: 0);
            },
          ),
          columnWidths: const {
            0: IntrinsicColumnWidth(),
            1: IntrinsicColumnWidth(),
            2: FlexColumnWidth(2.5),
            3: IntrinsicColumnWidth(),
            4: IntrinsicColumnWidth(),
            5: IntrinsicColumnWidth(),
          },
          columns: _buildColumns(),
          rows: [
            for (final del in pagedData.content)
              _buildRow(context, ref, del, personnelAsync.asData?.value ?? []),
          ],
          currentPage: pagedData.page,
          totalPages: pagedData.totalPages,
          totalElements: pagedData.totalElements,
          pageSize: pagedData.size,
          onPageChanged: (newPage) {
            ref.read(deliveryFilterProvider.notifier).state = filter.copyWith(page: newPage);
          },
          emptyTitle: 'No Deliveries Found',
          emptyMessage: 'No delivery dispatches were found matching your criteria.',
        ),
      ),
    );
  }

  List<DataColumn> _buildColumns() {
    return const [
      DataColumn(label: Text('Tracking #')),
      DataColumn(label: Text('Order #')),
      DataColumn(label: Text('Delivery Person')),
      DataColumn(label: Text('Expected Date')),
      DataColumn(label: Text('Delivery Status')),
      DataColumn(label: Text('Actions')),
    ];
  }

  DataRow _buildRow(BuildContext context, WidgetRef ref, DeliveryModel delivery, List<DeliveryPersonModel> personnel) {
    return DataRow(
      cells: [
        // Tracking Number
        DataCell(
          InkWell(
            onTap: () => context.go('/admin/deliveries/${delivery.id}'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.warmCream,
                borderRadius: AppSpacing.roundedSm,
                border: Border.all(color: AppColors.border),
              ),
              child: Text(
                delivery.trackingNumber,
                style: AppTypography.codeSmall.copyWith(color: AppColors.earthBrown, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ),

        // Order Number
        DataCell(
          Text(delivery.orderNumber ?? 'ORD-${delivery.orderId}', style: AppTypography.tableCellBold),
        ),

        // Delivery Person
        DataCell(
          Text(
            delivery.deliveryPersonName != null
                ? '${delivery.deliveryPersonName} (${delivery.deliveryPersonPhone ?? ""})'
                : 'Unassigned',
            style: AppTypography.tableCell.copyWith(
              fontSize: 12,
              fontWeight: delivery.deliveryPersonName != null ? FontWeight.w600 : FontWeight.w400,
              color: delivery.deliveryPersonName != null ? AppColors.textPrimary : AppColors.textTertiary,
            ),
          ),
        ),

        // Expected Date
        DataCell(
          Text(
            delivery.expectedDeliveryDate != null
                ? DateFormatter.formatDate(delivery.expectedDeliveryDate)
                : '—',
            style: AppTypography.tableCellSecondary,
          ),
        ),

        // Status Badge
        DataCell(AppStatusBadge(status: delivery.status)),

        // Actions
        DataCell(
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.person_add_alt_1_outlined, size: 18, color: AppColors.earthBrown),
                tooltip: 'Assign / Reassign Executive',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () async {
                  final assigned = await AssignDeliveryDialog.show(
                    context,
                    delivery: delivery,
                    personnelList: personnel,
                    onAssign: (personId, date) async {
                      final repo = ref.read(deliveryRepositoryProvider);
                      await repo.assignDelivery(delivery.id, orderId: delivery.orderId, deliveryPersonId: personId, expectedDate: date);
                    },
                  );

                  if (assigned == true) {
                    ref.invalidate(deliveriesListProvider);
                  }
                },
              ),
              IconButton(
                icon: const Icon(Icons.visibility_outlined, size: 18, color: AppColors.textSecondary),
                tooltip: 'View Dispatch Timeline',
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                padding: const EdgeInsets.all(4),
                onPressed: () => context.go('/admin/deliveries/${delivery.id}'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
