import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/providers/notification_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class TriggerFormView extends ConsumerStatefulWidget {
  const TriggerFormView({super.key});

  @override
  ConsumerState<TriggerFormView> createState() => _TriggerFormViewState();
}

class _TriggerFormViewState extends ConsumerState<TriggerFormView> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _conditionController = TextEditingController();
  final _templateController = TextEditingController();
  final _fallbackCustomerController =
      TextEditingController(text: 'Valued Customer');
  final _fallbackTrackingController =
      TextEditingController(text: 'kkvcotton.in/orders');

  String _eventType = 'ORDER_PLACED';
  String _recipientGroup = 'CUSTOMER';
  bool _emailEnabled = true;
  bool _smsEnabled = false;
  bool _pushEnabled = true;
  bool _isSaving = false;

  static const List<String> _variables = [
    '{{customer_name}}',
    '{{order_id}}',
    '{{order_total}}',
    '{{sku_name}}',
    '{{lot_id}}',
    '{{tracking_url}}',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _conditionController.dispose();
    _templateController.dispose();
    _fallbackCustomerController.dispose();
    _fallbackTrackingController.dispose();
    super.dispose();
  }

  void _insertVariable(String token) {
    final text = _templateController.text;
    final sel = _templateController.selection;
    final offset = sel.isValid && sel.start >= 0 ? sel.start : text.length;
    final prefix = text.substring(0, offset);
    final suffix = text.substring(offset);
    final sep = prefix.isEmpty || prefix.endsWith(' ') || prefix.endsWith('\n')
        ? ''
        : ' ';
    final updated = '$prefix$sep$token$suffix';
    _templateController.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(
        offset: prefix.length + sep.length + token.length,
      ),
    );
  }

  String _eventGroupForEvent(String eventType) {
    switch (eventType) {
      case 'REFUND_SETTLED':
        return 'PAYMENTS_RETURNS';
      case 'LOW_STOCK_ALERT':
        return 'INVENTORY';
      case 'LOT_STAGE_PENDING':
        return 'TRACEABILITY';
      default:
        return 'ORDERS_DELIVERY';
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (!_emailEnabled && !_smsEnabled && !_pushEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppColors.warningDark,
          content: Text('Please select at least one active delivery channel.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final name = _nameController.text.trim();
      final body = _templateController.text.trim();
      final condition = _conditionController.text.trim();
      final description = condition.isNotEmpty ? '$condition — $body' : body;

      await ref.read(notificationRepositoryProvider).createTrigger({
        'name': name,
        'description': description,
        'eventType': _eventType,
        'eventGroup': _eventGroupForEvent(_eventType),
        'targetAudience': _recipientGroup,
        'conditionRule': condition.isEmpty ? null : condition,
        'emailEnabled': _emailEnabled,
        'smsEnabled': _smsEnabled,
        'pushEnabled': _pushEnabled,
        'templateSubject': name,
        'templateBody': body,
        'smsTemplateBody': body,
        'pushTemplateTitle': name,
        'pushTemplateBody': body,
        'fallbackCustomerName': _fallbackCustomerController.text.trim(),
        'fallbackTrackingUrl': _fallbackTrackingController.text.trim(),
        'active': true,
      });

      ref.invalidate(dedicatedTriggersListProvider);
      ref.invalidate(triggersListProvider);

      if (mounted) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              backgroundColor: AppColors.successDark,
              content: Text('Trigger "$name" created successfully.'),
            ),
          );
        context.go('/admin/notifications/triggers');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to create trigger: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);

    return AdminLayout(
      title: 'Create Automated Trigger',
      subtitle:
          'Define a store or warehouse event, add an optional threshold condition, and assign delivery channels.',
      breadcrumbs: const [
        'KKV Cotton',
        'Notifications',
        'Triggers',
        'Create Trigger',
      ],
      backLabel: 'Back to Automated Triggers',
      onBack: () => context.go('/admin/notifications/triggers'),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Form(
        key: _formKey,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surfaceCard,
            borderRadius: AppSpacing.roundedLg,
            border: Border.all(color: AppColors.borderSubtle),
            boxShadow: AppSpacing.cardShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              AppTextField(
                label: 'Trigger name',
                hint: 'e.g., High-Value Order Priority Alert',
                controller: _nameController,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Trigger name is required'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              LayoutBuilder(
                builder: (context, constraints) {
                  final twoCols = constraints.maxWidth >= 560;
                  final eventDropdown = AppFormDropdown<String>(
                    label: 'When event occurs',
                    value: _eventType,
                    items: const [
                      DropdownMenuItem(
                        value: 'ORDER_PLACED',
                        child: Text('Order Placed (Razorpay Captured)'),
                      ),
                      DropdownMenuItem(
                        value: 'SHIPMENT_DISPATCHED',
                        child: Text('Shipment Dispatched via Delhivery'),
                      ),
                      DropdownMenuItem(
                        value: 'OUT_FOR_DELIVERY',
                        child: Text('Out for Delivery'),
                      ),
                      DropdownMenuItem(
                        value: 'REFUND_SETTLED',
                        child: Text('Refund Initiated & Settled'),
                      ),
                      DropdownMenuItem(
                        value: 'LOW_STOCK_ALERT',
                        child: Text('Low Stock Threshold Alert'),
                      ),
                      DropdownMenuItem(
                        value: 'LOT_STAGE_PENDING',
                        child: Text('Cotton Lot Stage Pending Sign-off'),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _eventType = v ?? 'ORDER_PLACED'),
                  );
                  final recipientDropdown = AppFormDropdown<String>(
                    label: 'Notify recipient group',
                    value: _recipientGroup,
                    items: const [
                      DropdownMenuItem(
                        value: 'CUSTOMER',
                        child: Text('Customer'),
                      ),
                      DropdownMenuItem(
                        value: 'ADMIN',
                        child: Text('Admin Ops'),
                      ),
                    ],
                    onChanged: (v) =>
                        setState(() => _recipientGroup = v ?? 'CUSTOMER'),
                  );

                  if (twoCols) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: eventDropdown),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(child: recipientDropdown),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      eventDropdown,
                      const SizedBox(height: AppSpacing.md),
                      recipientDropdown,
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Condition rule (optional)',
                hint: 'e.g., Order total >= ₹10,000 or SKU units <= 15',
                controller: _conditionController,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Active channels',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              LayoutBuilder(
                builder: (context, constraints) {
                  final cards = [
                    _ChannelSelectCard(
                      label: 'Email',
                      selected: _emailEnabled,
                      onTap: () =>
                          setState(() => _emailEnabled = !_emailEnabled),
                    ),
                    _ChannelSelectCard(
                      label: 'SMS',
                      selected: _smsEnabled,
                      onTap: () => setState(() => _smsEnabled = !_smsEnabled),
                    ),
                    _ChannelSelectCard(
                      label: 'In-App Push',
                      selected: _pushEnabled,
                      onTap: () => setState(() => _pushEnabled = !_pushEnabled),
                    ),
                  ];
                  if (constraints.maxWidth >= 540) {
                    return Row(
                      children: [
                        for (int i = 0; i < cards.length; i++) ...[
                          if (i > 0) const SizedBox(width: AppSpacing.sm),
                          Expanded(child: cards[i]),
                        ],
                      ],
                    );
                  }
                  return Column(
                    children: [
                      for (int i = 0; i < cards.length; i++) ...[
                        if (i > 0) const SizedBox(height: AppSpacing.xs),
                        cards[i],
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: AppSpacing.md),
              AppTextField(
                label: 'Initial message template',
                hint:
                    'Write the default message using variables like {{order_id}} or {{customer_name}}...',
                controller: _templateController,
                maxLines: 4,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? 'Initial message template is required'
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.warmCream.withValues(alpha: 0.48),
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Default variables (click to insert)',
                      style: AppTypography.labelMedium.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Wrap(
                      spacing: AppSpacing.sm,
                      runSpacing: AppSpacing.sm,
                      children: [
                        for (final token in _variables)
                          ActionChip(
                            label: Text(
                              '+ $token',
                              style: AppTypography.captionBold.copyWith(
                                color: AppColors.earthBrownDark,
                              ),
                            ),
                            backgroundColor: AppColors.surface,
                            side: const BorderSide(
                              color: AppColors.borderSubtle,
                            ),
                            materialTapTargetSize:
                                MaterialTapTargetSize.shrinkWrap,
                            onPressed: () => _insertVariable(token),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.md),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final twoCols = constraints.maxWidth >= 560;
                        final leftField = AppTextField(
                          label: 'Fallback for {{customer_name}}',
                          controller: _fallbackCustomerController,
                        );
                        final rightField = AppTextField(
                          label: 'Fallback for {{tracking_url}}',
                          controller: _fallbackTrackingController,
                        );
                        if (twoCols) {
                          return Row(
                            children: [
                              Expanded(child: leftField),
                              const SizedBox(width: AppSpacing.md),
                              Expanded(child: rightField),
                            ],
                          );
                        }
                        return Column(
                          children: [
                            leftField,
                            const SizedBox(height: AppSpacing.sm),
                            rightField,
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Divider(height: 1, color: AppColors.borderSubtle),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                runSpacing: AppSpacing.sm,
                spacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  AppButton(
                    text: 'Cancel',
                    variant: AppButtonVariant.outline,
                    onPressed: _isSaving
                        ? null
                        : () => context.go('/admin/notifications/triggers'),
                  ),
                  AppButton(
                    text: 'Create Trigger',
                    icon: Icons.bolt_outlined,
                    isLoading: _isSaving,
                    onPressed: _isSaving ? null : _submit,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChannelSelectCard extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ChannelSelectCard({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedMd,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.warmCream.withValues(alpha: 0.45)
              : AppColors.surface,
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(
            color: selected ? AppColors.earthBrownDark : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              selected
                  ? Icons.check_circle
                  : Icons.radio_button_unchecked_outlined,
              size: 16,
              color: selected ? AppColors.earthBrownDark : AppColors.textDisabled,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
