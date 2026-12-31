import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/data/models/notification_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/providers/notification_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/notifications/presentation/widgets/trigger_rules_panel.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_filter_bar.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_search_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';

class NotificationTriggersView extends ConsumerStatefulWidget {
  const NotificationTriggersView({super.key});

  @override
  ConsumerState<NotificationTriggersView> createState() =>
      _NotificationTriggersViewState();
}

class _NotificationTriggersViewState
    extends ConsumerState<NotificationTriggersView> {
  final Map<int, NotificationTriggerModel> _pendingEdits = {};
  bool _isSaving = false;

  Future<void> _saveTriggerRules(
    List<NotificationTriggerModel> loadedTriggers,
  ) async {
    final targets = _pendingEdits.isNotEmpty
        ? _pendingEdits.values.toList()
        : loadedTriggers;
    if (targets.isEmpty) return;

    setState(() => _isSaving = true);
    try {
      await ref
          .read(notificationRepositoryProvider)
          .saveTriggerRulesBatch(
            targets.map((t) => t.toBatchUpdateJson()).toList(),
          );
      _pendingEdits.clear();
      ref.invalidate(dedicatedTriggersListProvider);
      ref.invalidate(triggersListProvider);

      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.successDark,
              content: Text('Automated trigger rules saved successfully.'),
            ),
          );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to save trigger rules: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final filter = ref.watch(triggersDedicatedFilterProvider);
    final triggersAsync = ref.watch(dedicatedTriggersListProvider);
    final loadedTriggers =
        triggersAsync.asData?.value ?? const <NotificationTriggerModel>[];

    return AdminLayout(
      title: 'Automated Notification Triggers',
      subtitle:
          'Configure event-driven alerts across Email, SMS, and In-App Push, and customize dynamic message templates.',
      breadcrumbs: const ['KKV Cotton', 'Notifications', 'Triggers'],
      backLabel: 'Back to Notification Management',
      onBack: () => context.go('/admin/notifications'),
      primaryAction: Wrap(
        spacing: AppSpacing.sm,
        runSpacing: AppSpacing.xs,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          AppButton(
            text: 'Save Rules',
            variant: AppButtonVariant.secondary,
            icon: Icons.save_outlined,
            isLoading: _isSaving,
            onPressed: _isSaving ? null : () => _saveTriggerRules(loadedTriggers),
          ),
          AppButton(
            text: 'Create Trigger',
            icon: Icons.add,
            onPressed: () => context.go('/admin/notifications/triggers/new'),
          ),
        ],
      ),
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AdminFilterBar(
            wideBreakpoint: 780,
            searchField: AppSearchField(
              hint: 'Search triggers by event name or variable...',
              initialValue: filter.search,
              onSearch: (val) {
                ref.read(triggersDedicatedFilterProvider.notifier).state =
                    filter.copyWith(search: val);
              },
            ),
            filters: [
              AdminFilterItem(
                desktopWidth: 190,
                child: AppDropdown<String?>(
                  value: filter.eventGroup,
                  hint: 'All Event Groups',
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        'All Event Groups',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'ORDERS_DELIVERY',
                      child: Text(
                        'Orders & Delivery',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'PAYMENTS_RETURNS',
                      child: Text(
                        'Payments & Returns',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'INVENTORY',
                      child: Text('Inventory', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'TRACEABILITY',
                      child: Text(
                        'Traceability',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                  onChanged: (val) {
                    ref.read(triggersDedicatedFilterProvider.notifier).state =
                        val == null
                        ? filter.copyWith(clearEventGroup: true)
                        : filter.copyWith(eventGroup: val);
                  },
                ),
              ),
              AdminFilterItem(
                desktopWidth: 175,
                child: AppDropdown<String?>(
                  value: filter.targetAudience,
                  hint: 'All Recipients',
                  isExpanded: true,
                  items: const [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(
                        'All Recipients',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'CUSTOMER',
                      child: Text('Customer', overflow: TextOverflow.ellipsis),
                    ),
                    DropdownMenuItem<String?>(
                      value: 'ADMIN',
                      child: Text('Admin Ops', overflow: TextOverflow.ellipsis),
                    ),
                  ],
                  onChanged: (val) {
                    ref.read(triggersDedicatedFilterProvider.notifier).state =
                        val == null
                        ? filter.copyWith(clearTargetAudience: true)
                        : filter.copyWith(targetAudience: val);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          triggersAsync.when(
            loading: () => Container(
              padding: const EdgeInsets.all(AppSpacing.xl),
              decoration: BoxDecoration(
                color: AppColors.surfaceCard,
                borderRadius: AppSpacing.roundedLg,
                border: Border.all(color: AppColors.borderSubtle),
              ),
              child: const LoadingIndicator(
                message: 'Loading automated notification triggers...',
              ),
            ),
            error: (err, _) => ErrorStateView(
              error: err,
              onRetry: () => ref.invalidate(dedicatedTriggersListProvider),
            ),
            data: (triggers) => TriggerRulesListPanel(
              triggers: triggers,
              pendingEdits: _pendingEdits,
              onTriggerChanged: (updated) {
                setState(() => _pendingEdits[updated.id] = updated);
              },
            ),
          ),
        ],
      ),
    );
  }
}
