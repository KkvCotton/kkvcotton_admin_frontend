import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_account_shell.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_empty_state_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import '../providers/saved_addresses_provider.dart';
import '../widgets/delete_address_dialog.dart';

class CustomerAddressesView extends ConsumerWidget {
  const CustomerAddressesView({super.key});

  Future<void> _confirmAndDelete(
    BuildContext context,
    WidgetRef ref,
    SavedAddressItem address,
  ) async {
    final confirmed = await showDeleteAddressConfirmDialog(context, address);
    if (!confirmed || !context.mounted) return;
    await ref.read(savedAddressesProvider.notifier).remove(address.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Saved address removed.',
          style: AppTypography.bodySmall.copyWith(color: AppColors.cottonWhite),
        ),
        backgroundColor: AppColors.deepCharcoal,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(savedAddressesProvider);
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = ResponsiveLayout.isMobile(context);
    final twoCols = screenWidth >= 760;

    return CustomerAccountShell(
      activeSection: CustomerAccountSection.addresses,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Row
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.end,
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.sm,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Saved Addresses',
                    style: (isMobile
                            ? AppTypography.headlineLarge
                            : AppTypography.displayMedium)
                        .copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Manage delivery locations for your KKV Cotton orders.',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 42,
                child: ElevatedButton.icon(
                  onPressed: () => context.push('/addresses/new'),
                  icon: const Icon(
                    Icons.add_location_alt_outlined,
                    size: 16,
                    color: AppColors.cottonWhite,
                  ),
                  label: Text(
                    'Add New Address',
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.cottonWhite,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.earthBrownDark,
                    foregroundColor: AppColors.cottonWhite,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppSpacing.roundedMd,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          if (addresses.isEmpty)
            CustomerEmptyStateCard(
              icon: Icons.location_on_outlined,
              title: 'No saved delivery addresses yet',
              description:
                  'Save your home or studio delivery locations for faster checkout across KKV Cotton.',
              primaryLabel: 'Add New Address',
              onPrimaryTap: () => context.push('/addresses/new'),
            )
          else if (!twoCols)
            Column(
              children: [
                for (var i = 0; i < addresses.length; i++) ...[
                  _SavedAddressCard(
                    address: addresses[i],
                    onSetDefault: () => ref
                        .read(savedAddressesProvider.notifier)
                        .setDefault(addresses[i].id),
                    onEdit: () =>
                        context.push('/addresses/${addresses[i].id}/edit'),
                    onDelete: () =>
                        _confirmAndDelete(context, ref, addresses[i]),
                  ),
                  if (i < addresses.length - 1)
                    const SizedBox(height: AppSpacing.md),
                ],
              ],
            )
          else
            Column(
              children: [
                for (var i = 0; i < addresses.length; i += 2) ...[
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _SavedAddressCard(
                            address: addresses[i],
                            onSetDefault: () => ref
                                .read(savedAddressesProvider.notifier)
                                .setDefault(addresses[i].id),
                            onEdit: () => context
                                .push('/addresses/${addresses[i].id}/edit'),
                            onDelete: () =>
                                _confirmAndDelete(context, ref, addresses[i]),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: (i + 1 < addresses.length)
                              ? _SavedAddressCard(
                                  address: addresses[i + 1],
                                  onSetDefault: () => ref
                                      .read(savedAddressesProvider.notifier)
                                      .setDefault(addresses[i + 1].id),
                                  onEdit: () => context.push(
                                    '/addresses/${addresses[i + 1].id}/edit',
                                  ),
                                  onDelete: () => _confirmAndDelete(
                                    context,
                                    ref,
                                    addresses[i + 1],
                                  ),
                                )
                              : const SizedBox.shrink(),
                        ),
                      ],
                    ),
                  ),
                  if (i + 2 < addresses.length)
                    const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _SavedAddressCard extends StatelessWidget {
  final SavedAddressItem address;
  final VoidCallback onSetDefault;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _SavedAddressCard({
    required this.address,
    required this.onSetDefault,
    required this.onEdit,
    required this.onDelete,
  });

  IconData _iconForLabel(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('work') || lower.contains('studio')) {
      return Icons.work_outline;
    }
    if (lower.contains('home')) {
      return Icons.home_outlined;
    }
    return Icons.location_on_outlined;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(
          color: address.isDefault
              ? AppColors.earthBrownDark
              : AppColors.borderSubtle,
          width: address.isDefault ? 1.5 : 1,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                _iconForLabel(address.label),
                size: 17,
                color: AppColors.earthBrownDark,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  address.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.titleLarge.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (address.isDefault)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Default Address',
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.earthBrownDark,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                InkWell(
                  onTap: onSetDefault,
                  borderRadius: AppSpacing.roundedSm,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 2,
                    ),
                    child: Text(
                      'Set as Default',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            address.recipientName,
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            address.formattedAddress,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
          if (address.phone.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'Phone: ${address.phone.trim()}',
              style: AppTypography.captionSmall.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              SizedBox(
                height: 32,
                child: OutlinedButton(
                  onPressed: onEdit,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.deepCharcoal,
                    side: const BorderSide(color: AppColors.border),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppSpacing.roundedMd,
                    ),
                  ),
                  child: Text(
                    'Edit',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              SizedBox(
                height: 32,
                child: OutlinedButton(
                  onPressed: onDelete,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: AppColors.surface,
                    foregroundColor: AppColors.error,
                    side: const BorderSide(color: AppColors.errorBorder),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    shape: const RoundedRectangleBorder(
                      borderRadius: AppSpacing.roundedMd,
                    ),
                  ),
                  child: Text(
                    'Delete',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
