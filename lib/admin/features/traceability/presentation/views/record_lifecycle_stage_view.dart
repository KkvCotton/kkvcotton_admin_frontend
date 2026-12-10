import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/models/traceability_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/providers/traceability_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/views/traceability_media_uploader.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/common/components/error_state_view.dart';
import 'package:kkvcotton_admin_frontend/common/components/loading_indicator.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class RecordLifecycleStageView extends ConsumerStatefulWidget {
  final int lotId;

  const RecordLifecycleStageView({super.key, required this.lotId});

  @override
  ConsumerState<RecordLifecycleStageView> createState() =>
      _RecordLifecycleStageViewState();
}

class _RecordLifecycleStageViewState
    extends ConsumerState<RecordLifecycleStageView> {
  final _formKey = GlobalKey<FormState>();
  final _facilityController = TextEditingController();
  final _inputQtyController = TextEditingController();
  final _outputYieldController = TextEditingController();
  final _unitsProducedController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime _completionDate = DateTime.now();
  String? _selectedStage;
  String _inspectionResult = 'PASS';
  int? _selectedProductId;
  List<TraceabilityMediaItemModel> _attachedMedia = [];
  bool _initializedFromLot = false;
  bool _isSubmitting = false;

  static final DateFormat _dateFormat = DateFormat('dd-MM-yyyy');

  static const List<Map<String, String>> _inspectionOptions = [
    {'value': 'PASS', 'label': 'Pass — Release to Next Stage'},
    {'value': 'CONDITIONAL_PASS', 'label': 'Conditional Pass — Monitor'},
    {'value': 'HOLD', 'label': 'Hold — Rework Required'},
  ];

  @override
  void dispose() {
    _facilityController.dispose();
    _inputQtyController.dispose();
    _outputYieldController.dispose();
    _unitsProducedController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _initFromLot(CottonLotModel lot) {
    if (_initializedFromLot) return;
    _initializedFromLot = true;

    final validStages = TraceabilityStageOption.all
        .where((s) => s.order >= lot.currentStageOrder)
        .toList();
    final next = validStages.firstWhere(
      (s) => s.order > lot.currentStageOrder,
      orElse: () => validStages.first,
    );
    _selectedStage = next.value;
    _selectedProductId = lot.linkedProductId;
    if (lot.unitsProduced != null) {
      _unitsProducedController.text = lot.unitsProduced.toString();
    }
  }

  Future<void> _pickCompletionDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _completionDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null && mounted) {
      setState(() => _completionDate = picked);
    }
  }

  Future<void> _submit(CottonLotModel lot) async {
    if (!(_formKey.currentState?.validate() ?? false) || _selectedStage == null) {
      return;
    }

    final inputQty = double.tryParse(_inputQtyController.text.trim());
    final outputYield = double.tryParse(_outputYieldController.text.trim());
    final unitsProduced = int.tryParse(_unitsProducedController.text.trim());

    setState(() => _isSubmitting = true);
    try {
      final payload = <String, dynamic>{
        'stage': _selectedStage,
        'completionDate': DateFormat('yyyy-MM-dd').format(_completionDate),
        if (_facilityController.text.trim().isNotEmpty)
          'facilityName': _facilityController.text.trim(),
        if (inputQty != null) 'inputQuantity': inputQty,
        if (outputYield != null) 'outputYield': outputYield,
        if (unitsProduced != null) 'unitsProduced': unitsProduced,
        'inspectionResult': _inspectionResult,
        if (_selectedProductId != null) 'linkedProductId': _selectedProductId,
        if (_notesController.text.trim().isNotEmpty)
          'notes': _notesController.text.trim(),
        if (_attachedMedia.isNotEmpty)
          'media': _attachedMedia.map((m) => m.toJson()).toList(),
      };

      await ref
          .read(traceabilityRepositoryProvider)
          .recordStage(lot.id, payload);
      ref.invalidate(traceabilityOverviewProvider);
      ref.invalidate(cottonLotsListProvider);
      ref.invalidate(cottonLotDetailProvider(lot.id));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Saved stage record for ${lot.lotCode}.'),
            backgroundColor: AppColors.deepCharcoal,
          ),
        );
        context.go('/admin/traceability/${lot.id}');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to save stage record: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  String _stripStageNumber(String label) {
    return label.replaceFirst(RegExp(r'^\d+\.\s*'), '');
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);
    final lotAsync = ref.watch(cottonLotDetailProvider(widget.lotId));

    return lotAsync.when(
      loading: () => AdminLayout(
        title: 'Record Lifecycle Stage',
        backLabel: 'Back to Lot Lifecycle',
        onBack: () => context.go('/admin/traceability/${widget.lotId}'),
        adminName: authState.admin?.fullName ?? 'Administrator',
        adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
        isSuperAdmin: authState.isSuperAdmin,
        onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
        child: const LoadingIndicator(message: 'Loading cotton lot details...'),
      ),
      error: (err, _) => AdminLayout(
        title: 'Record Lifecycle Stage',
        backLabel: 'Back to Traceability',
        onBack: () => context.go('/admin/traceability'),
        adminName: authState.admin?.fullName ?? 'Administrator',
        adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
        isSuperAdmin: authState.isSuperAdmin,
        onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
        child: ErrorStateView(
          error: err,
          onRetry: () =>
              ref.invalidate(cottonLotDetailProvider(widget.lotId)),
        ),
      ),
      data: (lot) {
        _initFromLot(lot);
        final nextOption = TraceabilityStageOption.all.firstWhere(
          (s) => s.value == _selectedStage,
          orElse: () => TraceabilityStageOption.all.last,
        );
        final fromName = _stripStageNumber(lot.currentStageLabel);
        final toName = _stripStageNumber(nextOption.label);

        return AdminLayout(
          title: 'Record Lifecycle Stage',
          subtitle:
              'Advance Lot #${lot.lotCode} from $fromName to $toName with QA verification.',
          breadcrumbs: [
            'Traceability',
            lot.lotCode,
            'Record Stage',
          ],
          backLabel: 'Back to Lot Lifecycle',
          onBack: () => context.go('/admin/traceability/${lot.id}'),
          topRightLabel: lot.lotCode,
          adminName: authState.admin?.fullName ?? 'Administrator',
          adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
          isSuperAdmin: authState.isSuperAdmin,
          onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
          child: Form(
            key: _formKey,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isTwoCol = constraints.maxWidth >= 880;
                final leftCol = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _buildTransitionCard(lot, isTwoCol),
                    const SizedBox(height: AppSpacing.md),
                    TraceabilityMediaUploaderCard(
                      title: 'Stage Evidence (Images & Video)',
                      subtitle:
                          'Upload mill processing photos and a short QA verification video for this lifecycle stage.',
                      photosTitle: 'Upload Stage Photos',
                      photosSubtitle: 'JPG, PNG, WebP · Max 5 MB each',
                      photoBadgeText: 'Attached',
                      videoTitle: 'Upload Process Video',
                      videoSubtitle: 'MP4, WebM · Max 60s / 50 MB',
                      items: _attachedMedia,
                      onChanged: (next) =>
                          setState(() => _attachedMedia = next),
                      onUpload: (bytes, name) => ref
                          .read(traceabilityRepositoryProvider)
                          .uploadTraceabilityMedia(bytes, name),
                    ),
                  ],
                );
                final rightCol = _buildRightPanel(context, lot);

                if (isTwoCol) {
                  return Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: leftCol),
                      const SizedBox(width: AppSpacing.lg),
                      Expanded(flex: 1, child: rightCol),
                    ],
                  );
                }

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    leftCol,
                    const SizedBox(height: AppSpacing.md),
                    rightCol,
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildTransitionCard(CottonLotModel lot, bool isTwoCol) {
    final validStages = TraceabilityStageOption.all
        .where((s) => s.order >= lot.currentStageOrder)
        .toList();

    final stageField = AppFormDropdown<String>(
      label: 'Next Stage',
      hint: 'Select next stage',
      value: _selectedStage,
      items: [
        for (final stage in validStages)
          DropdownMenuItem<String>(
            value: stage.value,
            child: Text(stage.label, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (val) {
        if (val != null) setState(() => _selectedStage = val);
      },
    );

    final completionDateField = _LabeledField(
      label: 'Completion Date',
      child: InkWell(
        onTap: _pickCompletionDate,
        borderRadius: AppSpacing.roundedMd,
        child: InputDecorator(
          decoration: _fieldDecoration('dd-MM-yyyy').copyWith(
            suffixIcon: const Icon(
              Icons.calendar_today_outlined,
              size: 16,
              color: AppColors.deepCharcoal,
            ),
          ),
          child: Text(
            _dateFormat.format(_completionDate),
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ),
    );

    final facilityField = _LabeledField(
      label: 'Processing Facility / Partner',
      child: TextFormField(
        controller: _facilityController,
        validator: (v) => (v == null || v.trim().isEmpty)
            ? 'Enter processing facility or partner'
            : null,
        decoration: _fieldDecoration('e.g. Auroville Botanical Dye House'),
      ),
    );

    final inputQtyField = _LabeledField(
      label: 'Input Quantity (meters / kg)',
      child: TextFormField(
        controller: _inputQtyController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
        ],
        decoration: _fieldDecoration('e.g. 540'),
      ),
    );

    final outputYieldField = _LabeledField(
      label: 'Output Yield (meters / kg)',
      child: TextFormField(
        controller: _outputYieldController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
        ],
        decoration: _fieldDecoration('e.g. 528'),
      ),
    );

    final notesField = _LabeledField(
      label: 'QA & Process Notes',
      child: TextFormField(
        controller: _notesController,
        maxLines: 3,
        decoration: _fieldDecoration(
          'Enter wash-fastness tests, yarn counts, or QA verification remarks...',
        ),
      ),
    );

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
          Text(
            'Stage Transition Details',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 18),
          if (isTwoCol)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: stageField),
                const SizedBox(width: 14),
                Expanded(child: completionDateField),
              ],
            )
          else ...[
            stageField,
            const SizedBox(height: 16),
            completionDateField,
          ],
          const SizedBox(height: 16),
          facilityField,
          const SizedBox(height: 16),
          if (isTwoCol)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: inputQtyField),
                const SizedBox(width: 14),
                Expanded(child: outputYieldField),
              ],
            )
          else ...[
            inputQtyField,
            const SizedBox(height: 16),
            outputYieldField,
          ],
          if (_selectedStage == 'FINISHED_PRODUCT') ...[
            const SizedBox(height: 16),
            _LabeledField(
              label: 'Units Produced (Optional)',
              child: TextFormField(
                controller: _unitsProducedController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: _fieldDecoration('e.g. 140'),
              ),
            ),
          ],
          const SizedBox(height: 16),
          notesField,
        ],
      ),
    );
  }

  Widget _buildRightPanel(BuildContext context, CottonLotModel lot) {
    final products =
        ref.watch(traceabilityProductOptionsProvider).valueOrNull ??
        const <ProductModel>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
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
              Text(
                'Quality Gate',
                style: AppTypography.titleLarge.copyWith(
                  fontWeight: FontWeight.w700,
                  color: AppColors.deepCharcoal,
                ),
              ),
              const SizedBox(height: 18),
              AppFormDropdown<String>(
                label: 'Inspection Result',
                hint: 'Select result',
                value: _inspectionResult,
                items: [
                  for (final opt in _inspectionOptions)
                    DropdownMenuItem<String>(
                      value: opt['value'],
                      child: Text(
                        opt['label']!,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _inspectionResult = val);
                },
              ),
              const SizedBox(height: 16),
              AppFormDropdown<int?>(
                label: 'Link Finished SKU (Optional)',
                hint: 'Pending SKU Link',
                value: products.any((p) => p.id == _selectedProductId)
                    ? _selectedProductId
                    : null,
                items: [
                  const DropdownMenuItem<int?>(
                    value: null,
                    child: Text('Pending SKU Link'),
                  ),
                  for (final p in products)
                    DropdownMenuItem<int?>(
                      value: p.id,
                      child: Text(
                        '${p.sku} · ${p.name}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                ],
                onChanged: (val) => setState(() => _selectedProductId = val),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ElevatedButton(
          onPressed: _isSubmitting ? null : () => _submit(lot),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.earthBrownDark,
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(vertical: 15),
            textStyle: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
            shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
          ),
          child: _isSubmitting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Save Stage Record'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _isSubmitting
              ? null
              : () => context.go('/admin/traceability/${lot.id}'),
          style: OutlinedButton.styleFrom(
            backgroundColor: AppColors.surface,
            foregroundColor: AppColors.deepCharcoal,
            side: const BorderSide(color: AppColors.border),
            padding: const EdgeInsets.symmetric(vertical: 15),
            textStyle: AppTypography.labelLarge.copyWith(
              fontWeight: FontWeight.w600,
              color: AppColors.deepCharcoal,
            ),
            shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedMd),
          ),
          child: const Text('Cancel'),
        ),
      ],
    );
  }

  InputDecoration _fieldDecoration(String hint) {
    return AppInputDecorations.form(hint: hint);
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
      children: [
        Text(
          label,
          style: AppTypography.labelMedium.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        child,
      ],
    );
  }
}
