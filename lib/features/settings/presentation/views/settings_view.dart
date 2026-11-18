import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/features/audit/presentation/providers/audit_provider.dart';

class SettingsView extends ConsumerStatefulWidget {
  const SettingsView({super.key});

  @override
  ConsumerState<SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends ConsumerState<SettingsView> {
  final _profileFormKey = GlobalKey<FormState>();
  final _passwordFormKey = GlobalKey<FormState>();

  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _phoneController = TextEditingController();

  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isSavingProfile = false;
  bool _isChangingPassword = false;

  @override
  void initState() {
    super.initState();
    final admin = ref.read(authNotifierProvider).admin;
    if (admin != null) {
      _firstNameController.text = admin.firstName;
      _lastNameController.text = admin.lastName ?? '';
      _phoneController.text = admin.phoneNumber ?? '';
    }
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleUpdateProfile() async {
    if (!(_profileFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isSavingProfile = true);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.updateProfile(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim().isNotEmpty ? _lastNameController.text.trim() : null,
        phoneNumber: _phoneController.text.trim().isNotEmpty ? _phoneController.text.trim() : null,
      );

      await ref.read(authNotifierProvider.notifier).checkAuthStatus();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Administrator profile updated successfully.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.error, content: Text('Update failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSavingProfile = false);
    }
  }

  Future<void> _handleChangePassword() async {
    if (!(_passwordFormKey.currentState?.validate() ?? false)) return;

    setState(() => _isChangingPassword = true);
    try {
      final repo = ref.read(authRepositoryProvider);
      await repo.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
        confirmPassword: _confirmPasswordController.text,
      );

      _currentPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            backgroundColor: AppColors.success,
            content: Text('Password updated successfully. Other active sessions revoked.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(backgroundColor: AppColors.error, content: Text('Password change failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isChangingPassword = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final admin = authState.admin;

    return AdminLayout(
      title: 'Store Configuration & Profile',
      subtitle: 'Manage administrative identity, authentication security credentials, and platform environment metadata',
      breadcrumbs: const ['KKV Cotton', 'System', 'Settings'],
      adminName: admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Admin Profile Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Form(
                key: _profileFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Administrator Profile', style: AppTypography.headlineSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Your personal contact information within the administrative directory', style: AppTypography.bodySmall),
                    const SizedBox(height: AppSpacing.lg),

                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'Username (Read-Only)',
                            initialValue: admin?.username ?? '',
                            enabled: false,
                            prefixIcon: const Icon(Icons.person, size: 20),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: AppTextField(
                            label: 'Email (Read-Only)',
                            initialValue: admin?.email ?? '',
                            enabled: false,
                            prefixIcon: const Icon(Icons.email, size: 20),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),

                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'First Name *',
                            controller: _firstNameController,
                            validator: (v) => FormValidators.required(v, 'First name is required'),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: AppTextField(
                            label: 'Last Name',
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

                    Align(
                      alignment: Alignment.centerRight,
                      child: AppButton(
                        text: 'Save Profile Changes',
                        isLoading: _isSavingProfile,
                        onPressed: _handleUpdateProfile,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Security & Password Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Form(
                key: _passwordFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Authentication & Password Security', style: AppTypography.headlineSmall),
                    const SizedBox(height: AppSpacing.xs),
                    Text('Update your admin account password. Active refresh sessions will be rotated.', style: AppTypography.bodySmall),
                    const SizedBox(height: AppSpacing.lg),

                    AppTextField(
                      label: 'Current Password *',
                      hint: 'Enter your existing password',
                      controller: _currentPasswordController,
                      obscureText: true,
                      prefixIcon: const Icon(Icons.lock_outline, size: 20),
                      validator: (v) => FormValidators.required(v, 'Current password is required'),
                    ),
                    const SizedBox(height: AppSpacing.md),

                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            label: 'New Password *',
                            hint: 'Minimum 8 characters with letters & numbers',
                            controller: _newPasswordController,
                            obscureText: true,
                            prefixIcon: const Icon(Icons.lock_reset, size: 20),
                            validator: (v) => FormValidators.password(v, minLength: 8),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: AppTextField(
                            label: 'Confirm New Password *',
                            hint: 'Re-enter new password',
                            controller: _confirmPasswordController,
                            obscureText: true,
                            prefixIcon: const Icon(Icons.lock_reset, size: 20),
                            validator: (v) => FormValidators.confirmPassword(v, _newPasswordController.text),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    Align(
                      alignment: Alignment.centerRight,
                      child: AppButton(
                        text: 'Update Password',
                        isLoading: _isChangingPassword,
                        onPressed: _handleChangePassword,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          const SizedBox(height: AppSpacing.lg),

          // Platform & Store Metadata Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Business Environment & Security Standards', style: AppTypography.headlineSmall),
                  const SizedBox(height: AppSpacing.md),
                  _buildMetaTile('Platform Name', AppConfig.appName),
                  _buildMetaTile('Backend Architecture', 'Java 21, Spring Boot, Spring Security, PostgreSQL'),
                  _buildMetaTile('API Gateway Endpoint', AppConfig.apiBaseUrl),
                  _buildMetaTile('Currency Specification', 'Indian Rupee (INR - ₹)'),
                  _buildMetaTile('Default Timezone', 'Asia/Kolkata (IST - UTC+05:30)'),
                  _buildMetaTile('Payment Gateway Architecture', 'Razorpay Webhook & Standard Checkout (Server-Owned Verification)'),
                  _buildMetaTile('Secret Key Storage', 'Exclusively maintained on backend environment variables'),
                ],
              ),
            ),
          ),

          // System Audit Trail (Super Admin Only)
          if (authState.isSuperAdmin) ...[
            const SizedBox(height: AppSpacing.lg),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('System Audit Trail & Compliance', style: AppTypography.headlineSmall),
                        IconButton(
                          icon: const Icon(Icons.refresh, size: 20),
                          tooltip: 'Refresh Audit Logs',
                          onPressed: () => ref.invalidate(auditLogsProvider),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Live records of administrative mutations and operational events from GET /api/v1/audit',
                      style: AppTypography.bodySmall,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    Consumer(
                      builder: (context, ref, _) {
                        final auditState = ref.watch(auditLogsProvider);
                        return auditState.when(
                          loading: () => const Center(
                            child: Padding(
                              padding: EdgeInsets.all(24.0),
                              child: CircularProgressIndicator(),
                            ),
                          ),
                          error: (err, _) => Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Text(
                              'Unable to load audit trail: $err',
                              style: const TextStyle(color: AppColors.error),
                            ),
                          ),
                          data: (paged) {
                            if (paged.content.isEmpty) {
                              return const Padding(
                                padding: EdgeInsets.all(16.0),
                                child: Text('No audit events recorded in the database yet.'),
                              );
                            }
                            return ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: paged.content.take(8).length,
                              separatorBuilder: (context, index) => const Divider(height: 12),
                              itemBuilder: (context, index) {
                                final log = paged.content[index];
                                return ListTile(
                                  dense: true,
                                  contentPadding: EdgeInsets.zero,
                                  leading: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppColors.warmCream,
                                      borderRadius: AppSpacing.roundedSm,
                                    ),
                                    child: const Icon(Icons.security, size: 18, color: AppColors.earthBrown),
                                  ),
                                  title: Text(
                                    '${log.action} • [${log.module}]',
                                    style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                                  ),
                                  subtitle: Text(
                                    'Admin ID: ${log.adminUserId ?? "SYS"} | IP: ${log.ipAddress ?? "local"} | Target: ${log.entityType ?? ""}:${log.entityId ?? ""}',
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  trailing: Text(
                                    DateFormatter.formatDateTime(log.createdAt),
                                    style: const TextStyle(fontSize: 11, color: AppColors.textTertiary),
                                  ),
                                );
                              },
                            );
                          },
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildMetaTile(String title, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary)),
          Flexible(
            child: SelectableText(
              value,
              textAlign: TextAlign.right,
              style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.w600, fontFamily: 'monospace'),
            ),
          ),
        ],
      ),
    );
  }
}
