import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/features/addresses/presentation/providers/saved_addresses_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/orders/presentation/views/my_orders_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/wishlist/presentation/providers/wishlist_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_account_shell.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_empty_state_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

const List<String> _weavePreferences = [
  '300 TC Organic Percale',
  '220 TC Mulmul',
  'Handspun Khadi',
  '600 GSM Combed Terry',
  'Unbleached Linen Weave',
];

class CustomerProfileView extends ConsumerStatefulWidget {
  const CustomerProfileView({super.key});

  @override
  ConsumerState<CustomerProfileView> createState() =>
      _CustomerProfileViewState();
}

class _CustomerProfileViewState extends ConsumerState<CustomerProfileView> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  String _preferredWeave = _weavePreferences.first;
  bool _initializedFromAuth = false;
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _syncControllersIfNeeded(CustomerAuthState auth) {
    if (_initializedFromAuth || !auth.isAuthenticated) return;
    _nameController.text = auth.customerName ?? '';
    _emailController.text = auth.customerEmail ?? '';
    _phoneController.text = auth.customerPhone ?? '';
    if (auth.preferredWeave != null &&
        _weavePreferences.contains(auth.preferredWeave)) {
      _preferredWeave = auth.preferredWeave!;
    }
    _initializedFromAuth = true;
  }

  String _initialsFor(String? rawName) {
    final trimmed = rawName?.trim() ?? '';
    if (trimmed.isEmpty) return 'KC';
    final parts = trimmed.split(RegExp(r'\s+'));
    if (parts.length == 1) {
      return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final phone = _phoneController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Full name cannot be empty.'),
          backgroundColor: AppColors.error,
        ),
      );
      return;
    }

    setState(() => _saving = true);
    await ref.read(customerAuthProvider.notifier).updateProfile(
          name: name,
          phone: phone,
          email: email.isNotEmpty ? email : null,
          preferredWeave: _preferredWeave,
        );
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Profile details updated.',
          style: AppTypography.bodySmall.copyWith(color: AppColors.cottonWhite),
        ),
        backgroundColor: AppColors.deepCharcoal,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(customerAuthProvider);
    final ordersAsync = ref.watch(customerMyOrdersProvider);
    final addresses = ref.watch(savedAddressesProvider);
    final wishlistIds = ref.watch(wishlistProvider);
    final isMobile = ResponsiveLayout.isMobile(context);

    _syncControllersIfNeeded(auth);

    if (!auth.isAuthenticated) {
      return CustomerAccountShell(
        activeSection: CustomerAccountSection.profile,
        child: CustomerEmptyStateCard(
          icon: Icons.person_outline,
          title: 'Sign in to your KKV Cotton account',
          description:
              'View your profile, track orders, manage delivery addresses, and keep your cotton passport preferences up to date.',
          primaryLabel: 'Sign In',
          onPrimaryTap: () => context.push('/login?redirect=/profile'),
          secondaryLabel: 'Create Account',
          onSecondaryTap: () => context.push('/register'),
        ),
      );
    }

    final ordersCount = ordersAsync.valueOrNull?.length ?? 0;
    SavedAddressItem? defaultAddress;
    if (addresses.isNotEmpty) {
      defaultAddress = addresses.firstWhere(
        (a) => a.isDefault,
        orElse: () => addresses.first,
      );
    }

    final customerIdLabel = auth.customerId != null
        ? '#KKV-CUST-${auth.customerId}'
        : '#KKV-MEMBER';

    return CustomerAccountShell(
      activeSection: CustomerAccountSection.profile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Profile Hero Card
          _buildProfileHeaderCard(
            auth: auth,
            customerIdLabel: customerIdLabel,
            isMobile: isMobile,
          ),
          const SizedBox(height: AppSpacing.md),

          // 2. Three Stat Cards Row
          _buildStatsRow(
            ordersCount: ordersCount,
            addressesCount: addresses.length,
            wishlistCount: wishlistIds.length,
            isMobile: isMobile,
          ),
          const SizedBox(height: AppSpacing.md),

          // 3. Personal Information Form Card
          _buildPersonalInfoCard(isMobile: isMobile),
          const SizedBox(height: AppSpacing.md),

          // 4. Default Delivery Address Summary Card
          _buildDefaultAddressBanner(
            defaultAddress: defaultAddress,
            isMobile: isMobile,
          ),
        ],
      ),
    );
  }

  Widget _buildProfileHeaderCard({
    required CustomerAuthState auth,
    required String customerIdLabel,
    required bool isMobile,
  }) {
    final displayName = (auth.customerName != null &&
            auth.customerName!.trim().isNotEmpty)
        ? auth.customerName!.trim()
        : 'KKV Customer';

    final contactParts = [
      if (auth.customerEmail != null && auth.customerEmail!.trim().isNotEmpty)
        auth.customerEmail!.trim(),
      if (auth.customerPhone != null && auth.customerPhone!.trim().isNotEmpty)
        auth.customerPhone!.trim(),
    ];

    final settingsButton = OutlinedButton.icon(
      onPressed: () => context.go('/settings'),
      icon: const Icon(
        Icons.settings_outlined,
        size: 16,
        color: AppColors.deepCharcoal,
      ),
      label: Text(
        'Account Settings',
        style: AppTypography.labelMedium.copyWith(
          color: AppColors.deepCharcoal,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.deepCharcoal,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 11,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.roundedMd,
        ),
      ),
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.warmCream.withValues(alpha: 0.65),
        borderRadius: AppSpacing.roundedXl,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: isMobile ? 26 : 30,
            backgroundColor: AppColors.earthBrownDark,
            child: Text(
              _initialsFor(displayName),
              style: AppTypography.titleLarge.copyWith(
                color: AppColors.cottonWhite,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacing.sm,
                  runSpacing: 4,
                  children: [
                    Text(
                      displayName,
                      style: AppTypography.headlineMedium.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.successLight,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Verified Member',
                        style: AppTypography.captionSmall.copyWith(
                          color: AppColors.successDark,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                if (contactParts.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    contactParts.join(' · '),
                    style: AppTypography.bodySmall.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: 2),
                Text(
                  'Verified Storefront Account · Customer ID $customerIdLabel',
                  style: AppTypography.captionSmall.copyWith(
                    color: AppColors.textTertiary,
                  ),
                ),
                if (isMobile) ...[
                  const SizedBox(height: AppSpacing.sm),
                  settingsButton,
                ],
              ],
            ),
          ),
          if (!isMobile) ...[
            const SizedBox(width: AppSpacing.md),
            settingsButton,
          ],
        ],
      ),
    );
  }

  Widget _buildStatsRow({
    required int ordersCount,
    required int addressesCount,
    required int wishlistCount,
    required bool isMobile,
  }) {
    final cards = [
      _AccountStatCard(
        label: 'Orders Placed',
        value: '$ordersCount',
        icon: Icons.inventory_2_outlined,
        onTap: () => context.go('/my-orders'),
      ),
      _AccountStatCard(
        label: 'Saved Addresses',
        value: '$addressesCount',
        icon: Icons.location_on_outlined,
        onTap: () => context.go('/addresses'),
      ),
      _AccountStatCard(
        label: 'Saved Wishlist',
        value: '$wishlistCount',
        icon: Icons.favorite_border,
        onTap: () => context.go('/wishlist'),
      ),
    ];

    if (isMobile) {
      return Column(
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            cards[i],
            if (i < cards.length - 1) const SizedBox(height: AppSpacing.sm),
          ],
        ],
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: AppSpacing.md),
          ],
        ],
      ),
    );
  }

  Widget _buildPersonalInfoCard({required bool isMobile}) {
    final nameField = _LabeledField(
      label: 'Full Name',
      child: _buildTextInput(
        controller: _nameController,
        hintText: 'Enter your full name',
      ),
    );

    final emailField = _LabeledField(
      label: 'Email Address',
      child: _buildTextInput(
        controller: _emailController,
        hintText: 'Enter your email address',
        keyboardType: TextInputType.emailAddress,
      ),
    );

    final phoneField = _LabeledField(
      label: 'Mobile Number',
      child: _buildTextInput(
        controller: _phoneController,
        hintText: '+91 98000 00000',
        keyboardType: TextInputType.phone,
      ),
    );

    final weaveField = _LabeledField(
      label: 'Preferred Textile Weave',
      child: AppDropdown<String>(
        value: _preferredWeave,
        isExpanded: true,
        height: 42,
        items: _weavePreferences
            .map(
              (w) => DropdownMenuItem<String>(
                value: w,
                child: Text(w),
              ),
            )
            .toList(),
        onChanged: (val) {
          if (val != null) setState(() => _preferredWeave = val);
        },
      ),
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Personal Information',
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Keep your contact details up to date for order tracking and cotton passport certificates.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: AppSpacing.md),
          if (isMobile) ...[
            nameField,
            const SizedBox(height: AppSpacing.md),
            emailField,
            const SizedBox(height: AppSpacing.md),
            phoneField,
            const SizedBox(height: AppSpacing.md),
            weaveField,
          ] else ...[
            Row(
              children: [
                Expanded(child: nameField),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: emailField),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(child: phoneField),
                const SizedBox(width: AppSpacing.md),
                Expanded(child: weaveField),
              ],
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: AppSpacing.md),
          Align(
            alignment: Alignment.centerRight,
            child: SizedBox(
              height: 42,
              child: ElevatedButton(
                onPressed: _saving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.earthBrownDark,
                  foregroundColor: AppColors.cottonWhite,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.lg,
                  ),
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppSpacing.roundedMd,
                  ),
                ),
                child: Text(
                  _saving ? 'Saving...' : 'Save Profile Changes',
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
    );
  }

  Widget _buildTextInput({
    required TextEditingController controller,
    required String hintText,
    TextInputType? keyboardType,
  }) {
    return Container(
      height: 42,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedMd,
        border: Border.all(color: AppColors.border),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: AppTypography.bodyMedium.copyWith(
          color: AppColors.deepCharcoal,
          fontWeight: FontWeight.w500,
        ),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTypography.bodySmall.copyWith(
            color: AppColors.textTertiary,
          ),
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildDefaultAddressBanner({
    required SavedAddressItem? defaultAddress,
    required bool isMobile,
  }) {
    final addressText = defaultAddress != null
        ? defaultAddress.formattedAddress
        : 'No default delivery address saved yet. Add one for faster checkout.';

    final manageButton = OutlinedButton(
      onPressed: () => context.go('/addresses'),
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surface,
        foregroundColor: AppColors.deepCharcoal,
        side: const BorderSide(color: AppColors.border),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 11,
        ),
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.roundedMd,
        ),
      ),
      child: Text(
        'Manage Addresses',
        style: AppTypography.labelMedium.copyWith(
          color: AppColors.deepCharcoal,
          fontWeight: FontWeight.w600,
        ),
      ),
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? AppSpacing.md : AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.home_outlined,
                      size: 16,
                      color: AppColors.earthBrownDark,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Default Delivery Address',
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  addressText,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                if (isMobile) ...[
                  const SizedBox(height: AppSpacing.sm),
                  manageButton,
                ],
              ],
            ),
          ),
          if (!isMobile) ...[
            const SizedBox(width: AppSpacing.md),
            manageButton,
          ],
        ],
      ),
    );
  }
}

class _AccountStatCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;

  const _AccountStatCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.roundedLg,
        side: const BorderSide(color: AppColors.borderSubtle),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      value,
                      style: AppTypography.headlineLarge.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: AppSpacing.roundedMd,
                ),
                child: Icon(
                  icon,
                  size: 18,
                  color: AppColors.earthBrownDark,
                ),
              ),
            ],
          ),
        ),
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
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
