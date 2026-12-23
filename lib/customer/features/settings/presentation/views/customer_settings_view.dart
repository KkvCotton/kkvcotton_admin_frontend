import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/network/customer_api_client.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_account_shell.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class CustomerSettingsView extends ConsumerStatefulWidget {
  const CustomerSettingsView({super.key});

  @override
  ConsumerState<CustomerSettingsView> createState() =>
      _CustomerSettingsViewState();
}

class _CustomerSettingsViewState extends ConsumerState<CustomerSettingsView> {
  bool? _twoFactorOtpState;
  bool? _orderUpdatesState;
  bool? _harvestReleasesState;
  bool? _wishlistAlertsState;

  Map<String, dynamic> get _savedMap =>
      ref.read(customerStorageProvider).getAccountSettings();

  bool get _twoFactorOtp =>
      _twoFactorOtpState ?? (_savedMap['twoFactorOtp'] as bool?) ?? true;
  bool get _orderUpdates =>
      _orderUpdatesState ?? (_savedMap['orderUpdates'] as bool?) ?? true;
  bool get _harvestReleases =>
      _harvestReleasesState ?? (_savedMap['harvestReleases'] as bool?) ?? true;
  bool get _wishlistAlerts =>
      _wishlistAlertsState ?? (_savedMap['wishlistAlerts'] as bool?) ?? false;

  Future<void> _persistSettings({
    bool? twoFactorOtp,
    bool? orderUpdates,
    bool? harvestReleases,
    bool? wishlistAlerts,
  }) async {
    final nextTwoFactor = twoFactorOtp ?? _twoFactorOtp;
    final nextOrders = orderUpdates ?? _orderUpdates;
    final nextHarvest = harvestReleases ?? _harvestReleases;
    final nextWishlist = wishlistAlerts ?? _wishlistAlerts;

    setState(() {
      _twoFactorOtpState = nextTwoFactor;
      _orderUpdatesState = nextOrders;
      _harvestReleasesState = nextHarvest;
      _wishlistAlertsState = nextWishlist;
    });

    await ref.read(customerStorageProvider).saveAccountSettings({
      'twoFactorOtp': nextTwoFactor,
      'orderUpdates': nextOrders,
      'harvestReleases': nextHarvest,
      'wishlistAlerts': nextWishlist,
    });
  }

  static const List<String> _deactivationReasons = [
    'Taking a break from shopping',
    'Receiving too many notifications',
    'Privacy or security concerns',
    'Using another account',
    'Other reason',
  ];

  Future<void> _confirmDeactivateAccount() async {
    String selectedReason = _deactivationReasons.first;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.45),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => Dialog(
          backgroundColor: AppColors.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: AppSpacing.roundedXl,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 440),
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: const BoxDecoration(
                          color: AppColors.errorLight,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          size: 22,
                          color: AppColors.error,
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(ctx).pop(false),
                        icon: const Icon(
                          Icons.close,
                          size: 20,
                          color: AppColors.textSecondary,
                        ),
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Deactivate your account?',
                    style: AppTypography.headlineSmall.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    'You will be signed out across all devices. Your past cotton orders and GOTS traceability passports will remain safely archived if you choose to reactivate later.',
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                  Text(
                    'Reason for deactivating (optional)',
                    style: AppTypography.labelSmall.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 6),
                  AppDropdown<String>(
                    value: selectedReason,
                    isExpanded: true,
                    height: 42,
                    items: _deactivationReasons
                        .map(
                          (reason) => DropdownMenuItem<String>(
                            value: reason,
                            child: Text(reason),
                          ),
                        )
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => selectedReason = val);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  const Divider(height: 1, color: AppColors.divider),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: OutlinedButton(
                            onPressed: () => Navigator.of(ctx).pop(false),
                            style: OutlinedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.deepCharcoal,
                              side: const BorderSide(color: AppColors.border),
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppSpacing.roundedMd,
                              ),
                            ),
                            child: Text(
                              'Keep Account',
                              style: AppTypography.labelLarge.copyWith(
                                color: AppColors.deepCharcoal,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: SizedBox(
                          height: 42,
                          child: ElevatedButton(
                            onPressed: () => Navigator.of(ctx).pop(true),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error,
                              foregroundColor: AppColors.cottonWhite,
                              elevation: 0,
                              shape: const RoundedRectangleBorder(
                                borderRadius: AppSpacing.roundedMd,
                              ),
                            ),
                            child: Text(
                              'Confirm Deactivation',
                              style: AppTypography.labelLarge.copyWith(
                                color: AppColors.cottonWhite,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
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
      await ref.read(customerAuthProvider.notifier).logout();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Account deactivated for this session.',
            style: AppTypography.bodySmall.copyWith(color: AppColors.cottonWhite),
          ),
          backgroundColor: AppColors.deepCharcoal,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(customerAuthProvider);
    final isMobile = ResponsiveLayout.isMobile(context);
    final targetEmail = (auth.customerEmail != null &&
            auth.customerEmail!.trim().isNotEmpty)
        ? auth.customerEmail!.trim()
        : 'your registered email';

    return CustomerAccountShell(
      activeSection: CustomerAccountSection.settings,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Account Settings',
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
            'Manage your password, security verification, and notification preferences.',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          // Card 1: Security & Password + Two-Factor OTP Verification
          Container(
            padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.roundedLg,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _SettingActionRow(
                  title: 'Security & Password',
                  subtitle:
                      'Protect your account with a strong password and one-time SMS/email verification.',
                  isMobile: isMobile,
                  trailing: OutlinedButton(
                    onPressed: () {
                      final identifier = auth.customerEmail?.trim() ?? '';
                      final route = identifier.isNotEmpty
                          ? '/forgot-password?identifier=${Uri.encodeComponent(identifier)}'
                          : '/forgot-password';
                      context.push(route);
                    },
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppColors.surface,
                      foregroundColor: AppColors.deepCharcoal,
                      side: const BorderSide(color: AppColors.border),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: 10,
                      ),
                      shape: const RoundedRectangleBorder(
                        borderRadius: AppSpacing.roundedMd,
                      ),
                    ),
                    child: Text(
                      'Reset Password',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const Divider(height: AppSpacing.xl, color: AppColors.divider),
                _SettingActionRow(
                  title: 'Two-Factor OTP Verification',
                  subtitle:
                      'Require a 6-digit verification code when signing in from a new browser.',
                  isMobile: isMobile,
                  trailing: InkWell(
                    onTap: () => _persistSettings(twoFactorOtp: !_twoFactorOtp),
                    borderRadius: AppSpacing.roundedMd,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _twoFactorOtp
                                ? Icons.check_circle
                                : Icons.radio_button_unchecked,
                            size: 18,
                            color: _twoFactorOtp
                                ? AppColors.earthBrownDark
                                : AppColors.textTertiary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _twoFactorOtp ? 'Enabled' : 'Disabled',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.deepCharcoal,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Card 2: Notification Preferences
          Container(
            padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.roundedLg,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Notification Preferences',
                  style: AppTypography.headlineSmall.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Choose which updates KKV Cotton sends to $targetEmail.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                const Divider(height: 1, color: AppColors.divider),
                _NotificationPrefRow(
                  title: 'Order & Delivery Updates',
                  subtitle:
                      'Dispatch alerts, courier tracking links, and return inspection confirmations.',
                  enabled: _orderUpdates,
                  onTap: () => _persistSettings(orderUpdates: !_orderUpdates),
                ),
                const Divider(height: 1, color: AppColors.divider),
                _NotificationPrefRow(
                  title: 'Harvest & New Lot Releases',
                  subtitle:
                      'Early access when seasonal Surabhi and Mulmul weaves leave the loom.',
                  enabled: _harvestReleases,
                  onTap: () =>
                      _persistSettings(harvestReleases: !_harvestReleases),
                ),
                const Divider(height: 1, color: AppColors.divider),
                _NotificationPrefRow(
                  title: 'Wishlist Restock Alerts',
                  subtitle:
                      'Notify me when saved cotton pieces return to stock.',
                  enabled: _wishlistAlerts,
                  onTap: () =>
                      _persistSettings(wishlistAlerts: !_wishlistAlerts),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Card 3: Deactivate Customer Account
          Container(
            padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: AppSpacing.roundedLg,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: _SettingActionRow(
              title: 'Deactivate Customer Account',
              titleColor: AppColors.error,
              subtitle:
                  'Temporarily disable sign-in while preserving your past cotton traceability records.',
              isMobile: isMobile,
              trailing: OutlinedButton(
                onPressed: auth.isAuthenticated
                    ? _confirmDeactivateAccount
                    : () => context.push('/login'),
                style: OutlinedButton.styleFrom(
                  backgroundColor: AppColors.surface,
                  foregroundColor: AppColors.error,
                  side: const BorderSide(color: AppColors.errorBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: 10,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
                child: Text(
                  auth.isAuthenticated ? 'Deactivate Account' : 'Sign In',
                  style: AppTypography.labelMedium.copyWith(
                    color: AppColors.error,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingActionRow extends StatelessWidget {
  final String title;
  final Color? titleColor;
  final String subtitle;
  final bool isMobile;
  final Widget trailing;

  const _SettingActionRow({
    required this.title,
    this.titleColor,
    required this.subtitle,
    required this.isMobile,
    required this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final textBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTypography.titleLarge.copyWith(
            color: titleColor ?? AppColors.deepCharcoal,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );

    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          textBlock,
          const SizedBox(height: AppSpacing.sm),
          trailing,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: textBlock),
        const SizedBox(width: AppSpacing.md),
        trailing,
      ],
    );
  }
}

class _NotificationPrefRow extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool enabled;
  final VoidCallback onTap;

  const _NotificationPrefRow({
    required this.title,
    required this.subtitle,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTypography.titleMedium.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Icon(
              enabled ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 20,
              color:
                  enabled ? AppColors.earthBrownDark : AppColors.textTertiary,
            ),
          ],
        ),
      ),
    );
  }
}
