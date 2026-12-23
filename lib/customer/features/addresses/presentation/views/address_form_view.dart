import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import '../providers/saved_addresses_provider.dart';
import '../widgets/delete_address_dialog.dart';

const List<String> _indianStates = [
  'Tamil Nadu',
  'Karnataka',
  'Kerala',
  'Andhra Pradesh',
  'Telangana',
  'Maharashtra',
  'Gujarat',
  'Delhi',
  'West Bengal',
  'Rajasthan',
  'Other',
];

const List<String> _addressTypes = ['Home', 'Work', 'Other'];

class AddressFormView extends ConsumerStatefulWidget {
  final int? addressId;

  const AddressFormView({super.key, this.addressId});

  @override
  ConsumerState<AddressFormView> createState() => _AddressFormViewState();
}

class _AddressFormViewState extends ConsumerState<AddressFormView> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _line1Ctrl = TextEditingController();
  final _pinCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();

  String _selectedState = _indianStates.first;
  String _selectedType = _addressTypes.first;
  bool _isDefault = true;
  bool _initialized = false;
  bool _submitting = false;

  bool get _isEditMode => widget.addressId != null;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _line1Ctrl.dispose();
    _pinCtrl.dispose();
    _cityCtrl.dispose();
    super.dispose();
  }

  void _initFieldsIfNeeded(
    SavedAddressItem? existing,
    CustomerAuthState auth,
  ) {
    if (_initialized) return;
    _initialized = true;

    if (existing != null) {
      _nameCtrl.text = existing.recipientName;
      _phoneCtrl.text = existing.phone;
      _line1Ctrl.text = existing.addressLine1;
      _pinCtrl.text = existing.postalCode;
      _cityCtrl.text = existing.city;
      _isDefault = existing.isDefault;

      if (_indianStates.contains(existing.state)) {
        _selectedState = existing.state;
      } else if (existing.state.trim().isNotEmpty) {
        _selectedState = 'Other';
      }

      final lowerLabel = existing.label.toLowerCase();
      if (lowerLabel.contains('work') || lowerLabel.contains('studio')) {
        _selectedType = 'Work';
      } else if (lowerLabel.contains('home')) {
        _selectedType = 'Home';
      } else {
        _selectedType = 'Other';
      }
    } else {
      _nameCtrl.text = auth.customerName ?? '';
      _phoneCtrl.text = auth.customerPhone ?? '';
      _cityCtrl.text = 'Coimbatore';
      _selectedState = 'Tamil Nadu';
      _selectedType = 'Home';
      _isDefault = true;
    }
  }

  Future<void> _submit(SavedAddressItem? existing) async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _submitting = true);
    final item = SavedAddressItem(
      id: existing?.id ?? DateTime.now().millisecondsSinceEpoch,
      label: _selectedType,
      recipientName: _nameCtrl.text.trim(),
      phone: _phoneCtrl.text.trim(),
      addressLine1: _line1Ctrl.text.trim(),
      city: _cityCtrl.text.trim(),
      state: _selectedState,
      postalCode: _pinCtrl.text.trim(),
      isDefault: _isDefault,
    );

    await ref.read(savedAddressesProvider.notifier).addOrUpdate(item);
    if (!mounted) return;
    setState(() => _submitting = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          existing != null
              ? 'Address updated successfully.'
              : 'New delivery address saved.',
          style: AppTypography.bodySmall.copyWith(color: AppColors.cottonWhite),
        ),
        backgroundColor: AppColors.deepCharcoal,
        behavior: SnackBarBehavior.floating,
      ),
    );
    context.go('/addresses');
  }

  Future<void> _handleDelete(SavedAddressItem existing) async {
    final confirmed = await showDeleteAddressConfirmDialog(context, existing);
    if (!confirmed || !mounted) return;

    await ref.read(savedAddressesProvider.notifier).remove(existing.id);
    if (!mounted) return;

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
    context.go('/addresses');
  }

  @override
  Widget build(BuildContext context) {
    final addresses = ref.watch(savedAddressesProvider);
    final auth = ref.watch(customerAuthProvider);
    final isMobile = ResponsiveLayout.isMobile(context);

    SavedAddressItem? existing;
    if (_isEditMode) {
      for (final item in addresses) {
        if (item.id == widget.addressId) {
          existing = item;
          break;
        }
      }
    }

    _initFieldsIfNeeded(existing, auth);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: AppSpacing.xl,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 740),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: InkWell(
                    onTap: () => context.go('/addresses'),
                    borderRadius: AppSpacing.roundedSm,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 4,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.arrow_back,
                            size: 16,
                            color: AppColors.textSecondary,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Back to Saved Addresses',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),

                Container(
                  padding: EdgeInsets.all(
                    isMobile ? AppSpacing.lg : AppSpacing.xl,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: AppSpacing.roundedXl,
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    existing != null
                                        ? 'Edit Address'
                                        : 'Add New Address',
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
                                    existing != null
                                        ? 'Update delivery details for your saved ${existing.label} address.'
                                        : 'Enter delivery details for faster checkout.',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (existing != null) ...[
                              const SizedBox(width: AppSpacing.md),
                              OutlinedButton(
                                onPressed: () => _handleDelete(existing!),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: AppColors.surface,
                                  foregroundColor: AppColors.error,
                                  side: const BorderSide(
                                    color: AppColors.errorBorder,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: 10,
                                  ),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppSpacing.roundedMd,
                                  ),
                                ),
                                child: Text(
                                  'Delete Address',
                                  style: AppTypography.labelSmall.copyWith(
                                    color: AppColors.error,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: AppSpacing.lg),

                        if (isMobile) ...[
                          _FormLabeledField(
                            label: 'Full Name',
                            child: _buildTextField(
                              controller: _nameCtrl,
                              hintText: 'Ananya Krishnan',
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'Full name is required'
                                  : null,
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _FormLabeledField(
                            label: 'Mobile Number',
                            child: _buildTextField(
                              controller: _phoneCtrl,
                              hintText: '+91 98422 41890',
                              keyboardType: TextInputType.phone,
                            ),
                          ),
                        ] else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _FormLabeledField(
                                  label: 'Full Name',
                                  child: _buildTextField(
                                    controller: _nameCtrl,
                                    hintText: 'Ananya Krishnan',
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'Full name is required'
                                            : null,
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _FormLabeledField(
                                  label: 'Mobile Number',
                                  child: _buildTextField(
                                    controller: _phoneCtrl,
                                    hintText: '+91 98422 41890',
                                    keyboardType: TextInputType.phone,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: AppSpacing.md),

                        _FormLabeledField(
                          label: 'House / Flat / Building & Street',
                          child: _buildTextField(
                            controller: _line1Ctrl,
                            hintText: 'e.g. 42, 12th Main Road, HAL 2nd Stage',
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Street address is required'
                                : null,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),

                        if (isMobile) ...[
                          _FormLabeledField(
                            label: 'PIN Code',
                            child: _buildTextField(
                              controller: _pinCtrl,
                              hintText: '560008',
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly,
                              ],
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _FormLabeledField(
                            label: 'City',
                            child: _buildTextField(
                              controller: _cityCtrl,
                              hintText: 'Bengaluru',
                              validator: (v) => (v == null || v.trim().isEmpty)
                                  ? 'City is required'
                                  : null,
                            ),
                          ),
                        ] else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _FormLabeledField(
                                  label: 'PIN Code',
                                  child: _buildTextField(
                                    controller: _pinCtrl,
                                    hintText: '560008',
                                    keyboardType: TextInputType.number,
                                    inputFormatters: [
                                      FilteringTextInputFormatter.digitsOnly,
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _FormLabeledField(
                                  label: 'City',
                                  child: _buildTextField(
                                    controller: _cityCtrl,
                                    hintText: 'Bengaluru',
                                    validator: (v) =>
                                        (v == null || v.trim().isEmpty)
                                            ? 'City is required'
                                            : null,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: AppSpacing.md),

                        if (isMobile) ...[
                          _FormLabeledField(
                            label: 'State',
                            child: AppDropdown<String>(
                              value: _selectedState,
                              isExpanded: true,
                              height: 42,
                              items: _indianStates
                                  .map(
                                    (s) => DropdownMenuItem<String>(
                                      value: s,
                                      child: Text(s),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => _selectedState = val);
                                }
                              },
                            ),
                          ),
                          const SizedBox(height: AppSpacing.md),
                          _FormLabeledField(
                            label: 'Address Type',
                            child: _buildAddressTypeRow(),
                          ),
                        ] else
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: _FormLabeledField(
                                  label: 'State',
                                  child: AppDropdown<String>(
                                    value: _selectedState,
                                    isExpanded: true,
                                    height: 42,
                                    items: _indianStates
                                        .map(
                                          (s) => DropdownMenuItem<String>(
                                            value: s,
                                            child: Text(s),
                                          ),
                                        )
                                        .toList(),
                                    onChanged: (val) {
                                      if (val != null) {
                                        setState(() => _selectedState = val);
                                      }
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(
                                child: _FormLabeledField(
                                  label: 'Address Type',
                                  child: _buildAddressTypeRow(),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: AppSpacing.md),

                        InkWell(
                          onTap: () =>
                              setState(() => _isDefault = !_isDefault),
                          borderRadius: AppSpacing.roundedSm,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _isDefault
                                      ? Icons.check_circle
                                      : Icons.radio_button_unchecked,
                                  size: 18,
                                  color: _isDefault
                                      ? AppColors.earthBrownDark
                                      : AppColors.textTertiary,
                                ),
                                const SizedBox(width: AppSpacing.sm),
                                Text(
                                  existing != null
                                      ? 'Default delivery address'
                                      : 'Set as my default delivery address',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.deepCharcoal,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.md),
                        const Divider(height: 1, color: AppColors.divider),
                        const SizedBox(height: AppSpacing.md),

                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            SizedBox(
                              height: 42,
                              child: OutlinedButton(
                                onPressed: () => context.go('/addresses'),
                                style: OutlinedButton.styleFrom(
                                  backgroundColor: AppColors.surface,
                                  foregroundColor: AppColors.deepCharcoal,
                                  side: const BorderSide(
                                    color: AppColors.border,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.lg,
                                  ),
                                  shape: const RoundedRectangleBorder(
                                    borderRadius: AppSpacing.roundedMd,
                                  ),
                                ),
                                child: Text(
                                  'Cancel',
                                  style: AppTypography.labelLarge.copyWith(
                                    color: AppColors.deepCharcoal,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            SizedBox(
                              height: 42,
                              child: ElevatedButton(
                                onPressed:
                                    _submitting ? null : () => _submit(existing),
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
                                  existing != null
                                      ? 'Update Address'
                                      : 'Save Address',
                                  style: AppTypography.labelLarge.copyWith(
                                    color: AppColors.cottonWhite,
                                    fontWeight: FontWeight.w600,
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddressTypeRow() {
    return Row(
      children: [
        for (var i = 0; i < _addressTypes.length; i++) ...[
          Expanded(
            child: InkWell(
              onTap: () => setState(() => _selectedType = _addressTypes[i]),
              borderRadius: AppSpacing.roundedMd,
              child: Container(
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: _selectedType == _addressTypes[i]
                      ? AppColors.warmCream
                      : AppColors.surface,
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(
                    color: _selectedType == _addressTypes[i]
                        ? AppColors.earthBrownDark
                        : AppColors.border,
                    width: _selectedType == _addressTypes[i] ? 1.5 : 1,
                  ),
                ),
                child: Text(
                  _addressTypes[i],
                  style: AppTypography.labelMedium.copyWith(
                    color: _selectedType == _addressTypes[i]
                        ? AppColors.earthBrownDark
                        : AppColors.textSecondary,
                    fontWeight: _selectedType == _addressTypes[i]
                        ? FontWeight.w700
                        : FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          if (i < _addressTypes.length - 1) const SizedBox(width: AppSpacing.xs),
        ],
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hintText,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    FormFieldValidator<String>? validator,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      style: AppTypography.bodyMedium.copyWith(
        color: AppColors.deepCharcoal,
        fontWeight: FontWeight.w500,
      ),
      decoration: InputDecoration(
        hintText: hintText,
        hintStyle: AppTypography.bodySmall.copyWith(
          color: AppColors.textTertiary,
        ),
        filled: true,
        fillColor: AppColors.surface,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: 12,
        ),
        border: const OutlineInputBorder(
          borderRadius: AppSpacing.roundedMd,
          borderSide: BorderSide(color: AppColors.border),
        ),
        enabledBorder: const OutlineInputBorder(
          borderRadius: AppSpacing.roundedMd,
          borderSide: BorderSide(color: AppColors.border),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: AppSpacing.roundedMd,
          borderSide: BorderSide(color: AppColors.earthBrownDark, width: 1.5),
        ),
      ),
    );
  }
}

class _FormLabeledField extends StatelessWidget {
  final String label;
  final Widget child;

  const _FormLabeledField({
    required this.label,
    required this.child,
  });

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
