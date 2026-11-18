import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/features/customers/presentation/providers/customer_provider.dart';

class CustomerDetailView extends ConsumerWidget {
  final int customerId;

  const CustomerDetailView({super.key, required this.customerId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authState = ref.watch(authNotifierProvider);
    final customerAsync = ref.watch(customerDetailProvider(customerId));

    return AdminLayout(
      title: 'Customer Details',
      subtitle: 'Customer profile, contact records, delivery addresses, and purchasing timeline',
      breadcrumbs: ['KKV Cotton', 'Users', 'Customer #$customerId'],
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: customerAsync.when(
        loading: () => const LoadingIndicator(message: 'Loading customer records from database...'),
        error: (err, _) => ErrorStateView(
          error: err,
          onRetry: () => ref.refresh(customerDetailProvider(customerId)),
        ),
        data: (customer) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Action Row
            Row(
              children: [
                AppButton(
                  text: 'Back to Customers',
                  icon: Icons.arrow_back,
                  variant: AppButtonVariant.outline,
                  onPressed: () => context.go('/customers'),
                ),
                const Spacer(),
                AppStatusBadge.active(customer.active),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),

            // Profile Overview Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 36,
                      backgroundColor: AppColors.warmCream,
                      child: Text(
                        customer.firstName.isNotEmpty ? customer.firstName[0].toUpperCase() : 'C',
                        style: const TextStyle(fontSize: 28, color: AppColors.earthBrown, fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(customer.fullName, style: AppTypography.headlineMedium),
                          const SizedBox(height: AppSpacing.xs),
                          Wrap(
                            spacing: AppSpacing.md,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.email_outlined, size: 16, color: AppColors.textTertiary),
                                  const SizedBox(width: 4),
                                  Text(customer.email, style: AppTypography.bodySmall),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.phone_outlined, size: 16, color: AppColors.textTertiary),
                                  const SizedBox(width: 4),
                                  Text(customer.phoneNumber, style: AppTypography.bodySmall),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.calendar_today_outlined, size: 16, color: AppColors.textTertiary),
                                  const SizedBox(width: 4),
                                  Text('Registered: ${DateFormatter.formatDate(customer.createdAt)}', style: AppTypography.bodySmall),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Quick Stats
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.md),
                      decoration: BoxDecoration(
                        color: AppColors.warmCream,
                        borderRadius: AppSpacing.roundedMd,
                      ),
                      child: Column(
                        children: [
                          Text('Total Spent', style: AppTypography.labelSmall),
                          const SizedBox(height: 2),
                          Text(CurrencyFormatter.format(customer.totalSpent), style: AppTypography.headlineSmall),
                          const SizedBox(height: 4),
                          Text('${customer.totalOrders} Completed Orders', style: AppTypography.labelSmall),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Saved Addresses
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Saved Delivery Addresses', style: AppTypography.headlineSmall),
                    const SizedBox(height: AppSpacing.md),
                    if (customer.addresses.isEmpty)
                      const Text('No delivery addresses on record for this customer.')
                    else
                      ListView.separated(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: customer.addresses.length,
                        separatorBuilder: (_, _) => const Divider(height: 16),
                        itemBuilder: (ctx, index) {
                          final addr = customer.addresses[index];
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.xs),
                                decoration: BoxDecoration(
                                  color: AppColors.warmCream,
                                  borderRadius: AppSpacing.roundedSm,
                                ),
                                child: Icon(
                                  addr.addressType == 'WORK' ? Icons.business : Icons.home_outlined,
                                  color: AppColors.earthBrown,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(addr.addressType, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                        if (addr.isDefault) ...[
                                          const SizedBox(width: AppSpacing.sm),
                                          Container(
                                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                            decoration: BoxDecoration(
                                              color: AppColors.successLight,
                                              borderRadius: AppSpacing.roundedSm,
                                            ),
                                            child: const Text('Default', style: TextStyle(color: AppColors.success, fontSize: 10, fontWeight: FontWeight.bold)),
                                          ),
                                        ],
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(addr.fullAddress, style: AppTypography.bodyMedium),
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
    );
  }
}
