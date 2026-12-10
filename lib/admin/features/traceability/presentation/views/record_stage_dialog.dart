import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/models/traceability_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/providers/traceability_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class RecordStageDialog extends ConsumerStatefulWidget {
  final CottonLotModel lot;

  const RecordStageDialog({super.key, required this.lot});

  static Future<bool?> show(BuildContext context, CottonLotModel lot) {
    return showDialog<bool>(
      context: context,
      builder: (_) => RecordStageDialog(lot: lot),
    );
  }

  @override
  ConsumerState<RecordStageDialog> createState() => _RecordStageDialogState();
}

class _RecordStageDialogState extends ConsumerState<RecordStageDialog> {
  final _formKey = GlobalKey<FormState>();
  final _facilityController = TextEditingController();
  final _locationController = TextEditingController();
  final _operatorController = TextEditingController();
  final _outputWeightController = TextEditingController();
  final _certCodeController = TextEditingController();
  final _notesController = TextEditingController();

  late String _selectedStage;
  late String _certificationType;
  int? _selectedProductId;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final availableStages = TraceabilityStageOption.all
        .where((s) => s.order >= widget.lot.currentStageOrder)
        .toList();
    final nextStage = availableStages.firstWhere(
      (s) => s.order > widget.lot.currentStageOrder,
      orElse: () => availableStages.first,
    );
    _selectedStage = nextStage.value;
    _certificationType = widget.lot.certificationType;
    _certCodeController.text = widget.lot.certificationCode ?? '';
    _selectedProductId = widget.lot.linkedProductId;
  }

  @override
  void dispose() {
    _facilityController.dispose();
    _locationController.dispose();
    _operatorController.dispose();
    _outputWeightController.dispose();
    _certCodeController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _isSubmitting = true);
    try {
      final parsedWeight = double.tryParse(_outputWeightController.text.trim());
      final payload = <String, dynamic>{
        'stage': _selectedStage,
        if (_facilityController.text.trim().isNotEmpty)
          'facilityName': _facilityController.text.trim(),
        if (_locationController.text.trim().isNotEmpty)
          'location': _locationController.text.trim(),
        if (_operatorController.text.trim().isNotEmpty)
          'operatorName': _operatorController.text.trim(),
        if (parsedWeight != null) 'outputWeightKg': parsedWeight,
        if (_selectedProductId != null) 'linkedProductId': _selectedProductId,
        'certificationType': _certificationType,
        'certificationCode': _certCodeController.text.trim(),
        if (_notesController.text.trim().isNotEmpty)
          'notes': _notesController.text.trim(),
      };

      await ref
          .read(traceabilityRepositoryProvider)
          .recordStage(widget.lot.id, payload);
      ref.invalidate(traceabilityOverviewProvider);
      ref.invalidate(cottonLotsListProvider);
      ref.invalidate(cottonLotDetailProvider(widget.lot.id));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Updated lifecycle stage for ${widget.lot.lotCode}.'),
            backgroundColor: AppColors.deepCharcoal,
          ),
        );
        Navigator.of(context).pop(true);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to record stage: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final validStages = TraceabilityStageOption.all
        .where((s) => s.order >= widget.lot.currentStageOrder)
        .toList();
    final products =
        ref.watch(traceabilityProductOptionsProvider).valueOrNull ??
        const <ProductModel>[];

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: AppColors.warmCream,
                          borderRadius: AppSpacing.roundedMd,
                        ),
                        child: const Icon(
                          Icons.timeline_rounded,
                          color: AppColors.earthBrown,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Record Lifecycle Stage · ${widget.lot.lotCode}',
                              style: AppTypography.titleLarge.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepCharcoal,
                              ),
                            ),
                            Text(
                              '${widget.lot.farmOrigin} · Current: ${widget.lot.currentStageLabel}',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        icon: const Icon(Icons.close, size: 20),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  AppFormDropdown<String>(
                    label: 'Lifecycle Stage *',
                    hint: 'Select stage',
                    value: _selectedStage,
                    items: [
                      for (final stage in validStages)
                        DropdownMenuItem(
                          value: stage.value,
                          child: Text(
                            stage.label,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (val) {
                      if (val != null) setState(() => _selectedStage = val);
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _StageField(
                          label: 'Processing Facility / Mill',
                          child: TextFormField(
                            controller: _facilityController,
                            decoration: _inputDecoration(
                              'e.g. Coimbatore Spinning Mill',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _StageField(
                          label: 'Location',
                          child: TextFormField(
                            controller: _locationController,
                            decoration: _inputDecoration('e.g. Tiruppur'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _StageField(
                          label: 'Operator / Supervisor',
                          child: TextFormField(
                            controller: _operatorController,
                            decoration: _inputDecoration('Supervisor name'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _StageField(
                          label: 'Output Weight (kg)',
                          child: TextFormField(
                            controller: _outputWeightController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ],
                            decoration: _inputDecoration('Optional'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppFormDropdown<int?>(
                    label: 'Link Catalog SKU',
                    hint: 'Keep unassigned',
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
                    onChanged: (val) =>
                        setState(() => _selectedProductId = val),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: AppFormDropdown<String>(
                          label: 'Certification Status',
                          hint: 'Select status',
                          value: _certificationType,
                          items: [
                            for (final opt in CertificationOption.all)
                              DropdownMenuItem(
                                value: opt.value,
                                child: Text(
                                  opt.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              setState(() => _certificationType = val);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _StageField(
                          label: 'Certificate Code',
                          child: TextFormField(
                            controller: _certCodeController,
                            decoration: _inputDecoration('e.g. GOTS-IN-8841'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _StageField(
                    label: 'Stage Audit Notes',
                    child: TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: _inputDecoration(
                        'Quality metrics, dye lot, loom batch, or inspection remarks...',
                      ),
                    ),
                  ),
                  const SizedBox(height: 22),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      OutlinedButton(
                        onPressed: _isSubmitting
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: _isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.earthBrownDark,
                          foregroundColor: Colors.white,
                        ),
                        child: _isSubmitting
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Save Stage Record'),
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
  }

  InputDecoration _inputDecoration(String hint) {
    return AppInputDecorations.form(hint: hint);
  }
}

class _StageField extends StatelessWidget {
  final String label;
  final Widget child;

  const _StageField({required this.label, required this.child});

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
