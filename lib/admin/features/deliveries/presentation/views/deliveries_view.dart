import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_filter_bar.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_row_actions_menu.dart';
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

  static const Map<int, TableColumnWidth> _deliveryColumnWidths = {
    0: FlexColumnWidth(1.35),
    1: FlexColumnWidth(1.35),
    2: FlexColumnWidth(1.8),
    3: FlexColumnWidth(1.15),
    4: FlexColumnWidth(1.15),
    5: FixedColumnWidth(64),
  };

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminFilterBar(
            wideBreakpoint: 760,
            searchField: AppSearchField(
              hint: 'Search by tracking # or order #...',
              initialValue: filter.search,
              onSearch: (val) {
                ref.read(deliveryFilterProvider.notifier).state =
                    filter.copyWith(search: val, page: 0);
              },
            ),
            filters: [
              AdminFilterItem(
                desktopWidth: 205,
                child: AppDropdown<String?>(
                  value: filter.status,
                  hint: 'All Delivery Statuses',
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem(
                      value: null,
                      child: Text(
                        'All Delivery Statuses',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'ASSIGNED',
                      child: Text('Assigned', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'ACCEPTED',
                      child: Text('Accepted', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'PICKUP_PENDING',
                      child: Text(
                        'Pickup Pending',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'PICKED_UP',
                      child: Text('Picked Up', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'IN_TRANSIT',
                      child: Text(
                        'In Transit',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'OUT_FOR_DELIVERY',
                      child: Text(
                        'Out for Delivery',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem(
                      value: 'DELIVERED',
                      child: Text('Delivered', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'FAILED',
                      child: Text('Failed', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem(
                      value: 'RETURNED',
                      child: Text('Returned', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  onChanged: (val) {
                    ref.read(deliveryFilterProvider.notifier).state =
                        filter.copyWith(status: val, page: 0);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          deliveriesAsync.when(
            loading: () => AppDataTable<DeliveryModel>(
              minWidth: 840,
              columnSpacing: 14,
              columnWidths: _deliveryColumnWidths,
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
              minWidth: 840,
              columnSpacing: 14,
              tableTitle: 'Shipment Deliveries',
              columnWidths: _deliveryColumnWidths,
              columns: _buildColumns(),
              rows: [
                for (final del in pagedData.content)
                  _buildRow(context, ref, del, personnelAsync.asData?.value ?? []),
              ],
              currentPage: pagedData.page,
              totalPages: pagedData.totalPages,
              totalElements: pagedData.totalElements,
              pageSize: pagedData.size > 0 ? pagedData.size : filter.size,
              onPageChanged: (newPage) {
                ref.read(deliveryFilterProvider.notifier).state =
                    filter.copyWith(page: newPage);
              },
              onPageSizeChanged: (newSize) {
                ref.read(deliveryFilterProvider.notifier).state =
                    filter.copyWith(size: newSize, page: 0);
              },
              emptyTitle: 'No Deliveries Found',
              emptyMessage:
                  'No delivery dispatches were found matching your criteria.',
            ),
          ),
        ],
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
            style: AppTypography.tableCellBold.copyWith(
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
          Center(
            child: AdminRowActionsMenu(
              items: [
                AdminRowActionItem(
                  label: 'View Dispatch Timeline',
                  icon: Icons.visibility_outlined,
                  onTap: () => context.go('/admin/deliveries/${delivery.id}'),
                ),
                AdminRowActionItem(
                  label: 'Assign / Reassign Executive',
                  icon: Icons.person_add_alt_1_outlined,
                  onTap: () async {
                    final assigned = await AssignDeliveryDialog.show(
                      context,
                      delivery: delivery,
                      personnelList: personnel,
                      onAssign: (personId, date) async {
                        final repo = ref.read(deliveryRepositoryProvider);
                        await repo.assignDelivery(
                          delivery.id,
                          orderId: delivery.orderId,
                          deliveryPersonId: personId,
                          expectedDate: date,
                        );
                      },
                    );

                    if (assigned == true) {
                      ref.invalidate(deliveriesListProvider);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
