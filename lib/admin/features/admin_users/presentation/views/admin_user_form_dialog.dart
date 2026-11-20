import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/data/models/admin_profile_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/admin_users/data/repositories/admin_user_repository.dart';

class AdminUserFormDialog extends StatefulWidget {
  final AdminProfileModel? existingUser;
  final List<SystemRoleModel> availableRoles;
  final Future<void> Function(Map<String, dynamic> data) onSave;

  const AdminUserFormDialog({
    super.key,
    this.existingUser,
    required this.availableRoles,
    required this.onSave,
  });

  static Future<bool?> show(
    BuildContext context, {
    AdminProfileModel? existingUser,
    required List<SystemRoleModel> availableRoles,
    required Future<void> Function(Map<String, dynamic> data) onSave,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AdminUserFormDialog(
        existingUser: existingUser,
        availableRoles: availableRoles,
        onSave: onSave,
      ),
    );
  }

  @override
  State<AdminUserFormDialog> createState() => _AdminUserFormDialogState();
}

class _AdminUserFormDialogState extends State<AdminUserFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _usernameController;
  late final TextEditingController _emailController;
  late final TextEditingController _passwordController;
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _phoneController;

  final Set<String> _selectedRoles = {};
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final u = widget.existingUser;
    _usernameController = TextEditingController(text: u?.username);
    _emailController = TextEditingController(text: u?.email);
    _passwordController = TextEditingController();
    _firstNameController = TextEditingController(text: u?.firstName);
    _lastNameController = TextEditingController(text: u?.lastName);
    _phoneController = TextEditingController(text: u?.phoneNumber);

    if (u != null) {
      _selectedRoles.addAll(u.roles);
    } else {
      _selectedRoles.add('ROLE_PRODUCT_MANAGER');
    }
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _handleSubmit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedRoles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please designate at least one system role')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final data = <String, dynamic>{
        'firstName': _firstNameController.text.trim(),
        'lastName': _lastNameController.text.trim().isNotEmpty ? _lastNameController.text.trim() : null,
        'phoneNumber': _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : null,
        'roles': _selectedRoles.toList(),
      };

      if (widget.existingUser == null) {
        data['username'] = _usernameController.text.trim();
        data['email'] = _emailController.text.trim();
        data['password'] = _passwordController.text;
      } else {
        data['email'] = _emailController.text.trim();
      }

      await widget.onSave(data);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.error, content: Text(e.toString())),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingUser != null;

    return Dialog(
      shape: const RoundedRectangleBorder(borderRadius: AppSpacing.roundedLg),
      child: Container(
        width: 520,
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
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
                      child: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.earthBrown, size: 22),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Text(
                        isEdit ? 'Update Staff Administrator' : 'Provision Staff Administrator',
                        style: AppTypography.headlineSmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                if (!isEdit) ...[
                  Row(
                    children: [
                      Expanded(
                        child: AppTextField(
                          label: 'Username *',
                          hint: 'e.g. textiles_manager',
                          controller: _usernameController,
                          validator: (v) => FormValidators.required(v, 'Username is required'),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: AppTextField(
                          label: 'Email Address *',
                          hint: 'manager@kkvcotton.com',
                          controller: _emailController,
                          validator: FormValidators.email,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppSpacing.md),
                  AppTextField(
                    label: 'Initial Password *',
                    hint: 'Minimum 8 characters with numbers & letters',
                    controller: _passwordController,
                    obscureText: true,
                    validator: (v) => FormValidators.password(v, minLength: 8),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ] else ...[
                  AppTextField(
                    label: 'Email Address *',
                    hint: 'manager@kkvcotton.com',
                    controller: _emailController,
                    validator: FormValidators.email,
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                Row(
                  children: [
                    Expanded(
                      child: AppTextField(
                        label: 'First Name *',
                        hint: 'e.g. Ramesh',
                        controller: _firstNameController,
                        validator: (v) => FormValidators.required(v, 'First name is required'),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: AppTextField(
                        label: 'Last Name',
                        hint: 'e.g. Kumar',
                        controller: _lastNameController,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),

                AppTextField(
                  label: 'Contact Phone Number',
                  hint: '10-digit mobile number',
                  controller: _phoneController,
                  validator: (v) => v != null && v.isNotEmpty ? FormValidators.phone(v) : null,
                ),
                const SizedBox(height: AppSpacing.lg),

                // Role Selection Checkboxes
                Text('Designated Administrative Roles *', style: AppTypography.labelMedium),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.all(AppSpacing.sm),
                  decoration: BoxDecoration(
                    color: AppColors.warmCream.withValues(alpha: 0.4),
                    borderRadius: AppSpacing.roundedMd,
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    children: [
                      for (final role in widget.availableRoles)
                        CheckboxListTile(
                          dense: true,
                          title: Text(
                            role.name.replaceFirst('ROLE_', ''),
                            style: AppTypography.titleSmall.copyWith(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          subtitle: role.description != null ? Text(role.description!, style: AppTypography.caption) : null,
                          value: _selectedRoles.contains(role.name),
                          activeColor: AppColors.earthBrown,
                          onChanged: (checked) {
                            setState(() {
                              if (checked == true) {
                                _selectedRoles.add(role.name);
                              } else {
                                _selectedRoles.remove(role.name);
                              }
                            });
                          },
                        ),
                    ],
                  ),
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
                      text: isEdit ? 'Save Changes' : 'Create Staff User',
                      isLoading: _isLoading,
                      onPressed: _handleSubmit,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
