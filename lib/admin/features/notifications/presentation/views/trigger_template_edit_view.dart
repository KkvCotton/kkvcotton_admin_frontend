import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/data/models/notification_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/providers/notification_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

enum _TemplateChannelTab { email, sms, push }

class TriggerTemplateEditView extends ConsumerStatefulWidget {
  final int triggerId;

  const TriggerTemplateEditView({super.key, required this.triggerId});

  @override
  ConsumerState<TriggerTemplateEditView> createState() =>
      _TriggerTemplateEditViewState();
}

class _TriggerTemplateEditViewState
    extends ConsumerState<TriggerTemplateEditView> {
  final _emailSubjectController = TextEditingController();
  final _emailBodyController = TextEditingController();
  final _smsBodyController = TextEditingController();
  final _pushTitleController = TextEditingController();
  final _pushBodyController = TextEditingController();

  _TemplateChannelTab _activeChannel = _TemplateChannelTab.email;
  NotificationTriggerModel? _trigger;
  bool _isLoading = true;
  Object? _loadError;
  bool _isSaving = false;

  static const List<String> _variables = [
    '{{customer_name}}',
    '{{order_id}}',
    '{{order_total}}',
    '{{traceability_url}}',
  ];

  @override
  void initState() {
    super.initState();
    _loadTrigger();
  }

  Future<void> _loadTrigger() async {
    setState(() {
      _isLoading = true;
      _loadError = null;
    });
    try {
      NotificationTriggerModel? cached;
      final dedicated = ref.read(dedicatedTriggersListProvider).asData?.value;
      final tabList = ref.read(triggersListProvider).asData?.value;
      for (final item in [...?dedicated, ...?tabList]) {
        if (item.id == widget.triggerId) {
          cached = item;
          break;
        }
      }

      final loaded =
          cached ??
          await ref
              .read(notificationRepositoryProvider)
              .getTriggerById(widget.triggerId);
      if (!mounted) return;
      _emailSubjectController.text = loaded.templateSubject.isNotEmpty
          ? loaded.templateSubject
          : loaded.name;
      _emailBodyController.text = loaded.templateBody.isNotEmpty
          ? loaded.templateBody
          : loaded.description;
      _smsBodyController.text = loaded.smsTemplateBody.isNotEmpty
          ? loaded.smsTemplateBody
          : loaded.templateBody;
      _pushTitleController.text = loaded.pushTemplateTitle.isNotEmpty
          ? loaded.pushTemplateTitle
          : loaded.templateSubject;
      _pushBodyController.text = loaded.pushTemplateBody.isNotEmpty
          ? loaded.pushTemplateBody
          : loaded.templateBody;
      setState(() {
        _trigger = loaded;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e;
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    _emailSubjectController.dispose();
    _emailBodyController.dispose();
    _smsBodyController.dispose();
    _pushTitleController.dispose();
    _pushBodyController.dispose();
    super.dispose();
  }

  TextEditingController get _currentBodyController => switch (_activeChannel) {
    _TemplateChannelTab.email => _emailBodyController,
    _TemplateChannelTab.sms => _smsBodyController,
    _TemplateChannelTab.push => _pushBodyController,
  };

  TextEditingController? get _currentSubjectController =>
      switch (_activeChannel) {
        _TemplateChannelTab.email => _emailSubjectController,
        _TemplateChannelTab.sms => null,
        _TemplateChannelTab.push => _pushTitleController,
      };

  void _insertVariable(String token) {
    final ctrl = _currentBodyController;
    final text = ctrl.text;
    final sel = ctrl.selection;
    final offset = sel.isValid && sel.start >= 0 ? sel.start : text.length;
    final prefix = text.substring(0, offset);
    final suffix = text.substring(offset);
    final sep = prefix.isEmpty || prefix.endsWith(' ') || prefix.endsWith('\n')
        ? ''
        : ' ';
    final updated = '$prefix$sep$token$suffix';
    ctrl.value = TextEditingValue(
      text: updated,
      selection: TextSelection.collapsed(
        offset: prefix.length + sep.length + token.length,
      ),
    );
    setState(() {});
  }

  String _renderSampleText(String raw) {
    final fallbackName = _trigger?.fallbackCustomerName ?? 'Ananya Deshmukh';
    final customerName = fallbackName == 'Valued Customer'
        ? 'Ananya Deshmukh'
        : fallbackName;
    final trackingUrl = _trigger?.fallbackTrackingUrl ?? 'kkvcotton.in/orders';
    return raw
        .replaceAll('{{customer_name}}', customerName)
        .replaceAll('{{order_id}}', '#KKV-24822')
        .replaceAll('{{order_number}}', '#KKV-24822')
        .replaceAll('{{order_total}}', '₹4,850')
        .replaceAll('{{amount}}', '₹4,850')
        .replaceAll('{{traceability_url}}', 'kkv.cotton/lot/LOT-204')
        .replaceAll('{{lot_id}}', 'LOT-204')
        .replaceAll('{{lot_code}}', 'LOT-204')
        .replaceAll('{{sku_name}}', 'Organic Mulmul Bedspread')
        .replaceAll('{{tracking_url}}', trackingUrl);
  }

  Future<void> _sendTest() async {
    final channelName = switch (_activeChannel) {
      _TemplateChannelTab.email => 'Email',
      _TemplateChannelTab.sms => 'SMS',
      _TemplateChannelTab.push => 'In-App Push',
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          backgroundColor: AppColors.earthBrownDark,
          content: Text(
            'Test $channelName preview rendered for order #KKV-24822 (Ananya Deshmukh).',
          ),
        ),
      );
  }

  Future<void> _saveTemplate() async {
    if (_trigger == null) return;
    setState(() => _isSaving = true);
    try {
      final updated = await ref
          .read(notificationRepositoryProvider)
          .updateTrigger(widget.triggerId, {
            'name': _trigger!.name,
            'description': _trigger!.description,
            'templateSubject': _emailSubjectController.text.trim(),
            'templateBody': _emailBodyController.text.trim(),
            'smsTemplateBody': _smsBodyController.text.trim(),
            'pushTemplateTitle': _pushTitleController.text.trim(),
            'pushTemplateBody': _pushBodyController.text.trim(),
            'emailEnabled': _trigger!.emailEnabled,
            'smsEnabled': _trigger!.smsEnabled,
            'pushEnabled': _trigger!.pushEnabled,
            'active': _trigger!.active,
          });
      ref.invalidate(dedicatedTriggersListProvider);
      ref.invalidate(triggersListProvider);
      if (mounted) {
        setState(() {
          _trigger = updated;
          _isSaving = false;
        });
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.successDark,
              content: Text('Trigger template saved successfully.'),
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to save template: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final isWide = MediaQuery.sizeOf(context).width >= 900;
    final triggerName = _trigger?.name ?? 'Trigger Rule';

    return AdminLayout(
      title: 'Edit Trigger Template',
      subtitle:
          'Customize Email, SMS, and In-App Push copy for $triggerName.',
      breadcrumbs: const [
        'KKV Cotton',
        'Notifications',
        'Triggers',
        'Edit Template',
      ],
      backLabel: 'Back to Automated Triggers',
      onBack: () => context.go('/admin/notifications/triggers'),
      primaryAction: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AppButton(
            text: 'Send Test',
            variant: AppButtonVariant.secondary,
            onPressed: _isLoading || _trigger == null ? null : _sendTest,
          ),
          AppButton(
            text: 'Save Template',
            icon: Icons.save_outlined,
            isLoading: _isSaving,
            onPressed: _isLoading || _isSaving || _trigger == null
                ? null
                : _saveTemplate,
          ),
        ],
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: _isLoading
          ? const SizedBox(
              height: 300,
              child: LoadingIndicator(message: 'Loading trigger template...'),
            )
          : (_loadError != null
                ? ErrorStateView(error: _loadError!, onRetry: _loadTrigger)
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Wrap(
                        spacing: AppSpacing.sm,
                        runSpacing: AppSpacing.sm,
                        children: [
                          _ChannelTabChip(
                            label: 'Email Template',
                            active: _activeChannel == _TemplateChannelTab.email,
                            onTap: () => setState(
                              () => _activeChannel = _TemplateChannelTab.email,
                            ),
                          ),
                          _ChannelTabChip(
                            label: 'SMS (TRAI DLT)',
                            active: _activeChannel == _TemplateChannelTab.sms,
                            onTap: () => setState(
                              () => _activeChannel = _TemplateChannelTab.sms,
                            ),
                          ),
                          _ChannelTabChip(
                            label: 'In-App Push',
                            active: _activeChannel == _TemplateChannelTab.push,
                            onTap: () => setState(
                              () => _activeChannel = _TemplateChannelTab.push,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacing.md),
                      const Divider(height: 1, color: AppColors.divider),
                      const SizedBox(height: AppSpacing.lg),
                      if (isWide)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 3, child: _buildEditorCard()),
                            const SizedBox(width: AppSpacing.lg),
                            Expanded(flex: 2, child: _buildSampleCard()),
                          ],
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildEditorCard(),
                            const SizedBox(height: AppSpacing.lg),
                            _buildSampleCard(),
                          ],
                        ),
                    ],
                  )),
    );
  }

  Widget _buildEditorCard() {
    final subjectCtrl = _currentSubjectController;
    final bodyCtrl = _currentBodyController;
    final charCount = bodyCtrl.text.length;

    return Container(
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
          if (subjectCtrl != null) ...[
            AppTextField(
              label: _activeChannel == _TemplateChannelTab.push
                  ? 'Push notification title'
                  : 'Subject line',
              hint: 'Your KKV Cotton order {{order_id}} is confirmed',
              controller: subjectCtrl,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: AppSpacing.md),
          ],
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Message body',
                style: AppTypography.labelMedium.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                '$charCount chars',
                style: AppTypography.caption.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: bodyCtrl,
            maxLines: 5,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textPrimary,
            ),
            decoration: AppInputDecorations.form(
              hint:
                  'Hi {{customer_name}}, thank you for your order {{order_id}}...',
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Insert dynamic variable',
            style: AppTypography.labelMedium.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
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
                  backgroundColor: AppColors.warmCream,
                  side: const BorderSide(color: AppColors.borderSubtle),
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onPressed: () => _insertVariable(token),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSampleCard() {
    final subjectCtrl = _currentSubjectController;
    final bodyCtrl = _currentBodyController;
    final channelPill = switch (_activeChannel) {
      _TemplateChannelTab.email => 'Email',
      _TemplateChannelTab.sms => 'SMS',
      _TemplateChannelTab.push => 'In-App Push',
    };

    final renderedSubject = subjectCtrl != null
        ? _renderSampleText(subjectCtrl.text.trim())
        : null;
    final renderedBody = _renderSampleText(bodyCtrl.text.trim());

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
        boxShadow: AppSpacing.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Rendered Sample',
                  style: AppTypography.titleMedium.copyWith(
                    color: AppColors.deepCharcoal,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: AppSpacing.roundedFull,
                ),
                child: Text(
                  channelPill,
                  style: AppTypography.captionBold.copyWith(
                    color: AppColors.earthBrownDark,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1, color: AppColors.borderSubtle),
          const SizedBox(height: AppSpacing.md),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.warmCream.withValues(alpha: 0.48),
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (renderedSubject != null && renderedSubject.isNotEmpty) ...[
                  Text(
                    renderedSubject,
                    style: AppTypography.titleSmall.copyWith(
                      color: AppColors.deepCharcoal,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                Text(
                  renderedBody.isNotEmpty
                      ? renderedBody
                      : 'Start typing a message body to preview rendered output.',
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Sample values use order #KKV-24822 (Ananya Deshmukh) for verification. DLT-registered SMS templates must preserve approved variable slots.',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}

class _ChannelTabChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ChannelTabChip({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppSpacing.roundedMd,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: active ? AppColors.earthBrownDark : AppColors.surface,
          borderRadius: AppSpacing.roundedMd,
          border: Border.all(
            color: active ? AppColors.earthBrownDark : AppColors.border,
          ),
        ),
        child: Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: active ? AppColors.cottonWhite : AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}
