import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/products/data/models/product_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/models/traceability_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/providers/traceability_provider.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class RegisterLotDialog extends ConsumerStatefulWidget {
  const RegisterLotDialog({super.key});

  static Future<bool?> show(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (_) => const RegisterLotDialog(),
    );
  }

  @override
  ConsumerState<RegisterLotDialog> createState() => _RegisterLotDialogState();
}

class _RegisterLotDialogState extends ConsumerState<RegisterLotDialog> {
  final _formKey = GlobalKey<FormState>();
  final _lotCodeController = TextEditingController();
  final _farmOriginController = TextEditingController();
  final _farmLocationController = TextEditingController();
  final _varietyController = TextEditingController();
  final _weightController = TextEditingController();
  final _certCodeController = TextEditingController();
  final _facilityController = TextEditingController();
  final _operatorController = TextEditingController();
  final _notesController = TextEditingController();

  String _certificationType = 'AUDIT_PENDING';
  int? _selectedProductId;
  DateTime? _harvestDate;
  bool _isSubmitting = false;

  @override
  void dispose() {
    _lotCodeController.dispose();
    _farmOriginController.dispose();
    _farmLocationController.dispose();
    _varietyController.dispose();
    _weightController.dispose();
    _certCodeController.dispose();
    _facilityController.dispose();
    _operatorController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickHarvestDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _harvestDate ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 2),
    );
    if (picked != null && mounted) {
      setState(() => _harvestDate = picked);
    }
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final weight = double.tryParse(_weightController.text.trim()) ?? 0;
    if (weight <= 0) return;

    setState(() => _isSubmitting = true);
    try {
      final payload = <String, dynamic>{
        if (_lotCodeController.text.trim().isNotEmpty)
          'lotCode': _lotCodeController.text.trim().toUpperCase(),
        'farmOrigin': _farmOriginController.text.trim(),
        if (_farmLocationController.text.trim().isNotEmpty)
          'farmLocation': _farmLocationController.text.trim(),
        'cottonVariety': _varietyController.text.trim(),
        'rawWeightKg': weight,
        if (_selectedProductId != null) 'linkedProductId': _selectedProductId,
        'certificationType': _certificationType,
        if (_certCodeController.text.trim().isNotEmpty)
          'certificationCode': _certCodeController.text.trim(),
        if (_harvestDate != null)
          'harvestDate': DateFormat('yyyy-MM-dd').format(_harvestDate!),
        if (_facilityController.text.trim().isNotEmpty)
          'facilityName': _facilityController.text.trim(),
        if (_operatorController.text.trim().isNotEmpty)
          'operatorName': _operatorController.text.trim(),
        if (_notesController.text.trim().isNotEmpty)
          'notes': _notesController.text.trim(),
      };

      await ref.read(traceabilityRepositoryProvider).registerLot(payload);
      ref.invalidate(traceabilityOverviewProvider);
      ref.invalidate(cottonLotsListProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Raw cotton lot registered successfully.'),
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
            content: Text('Failed to register lot: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final productsAsync = ref.watch(traceabilityProductOptionsProvider);
    final products = productsAsync.valueOrNull ?? const <ProductModel>[];

    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: AppSpacing.roundedXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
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
                          Icons.eco_outlined,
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
                              'Register Raw Cotton Lot',
                              style: AppTypography.titleLarge.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.deepCharcoal,
                              ),
                            ),
                            Text(
                              'Create a farm-origin batch to track lifecycle stages through to finished SKU.',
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
                  Row(
                    children: [
                      Expanded(
                        child: _FieldBox(
                          label: 'Lot ID (Auto if blank)',
                          child: TextFormField(
                            controller: _lotCodeController,
                            decoration: _inputDecoration('e.g. LOT-2026-CB01'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _FieldBox(
                          label: 'Raw Weight (kg) *',
                          child: TextFormField(
                            controller: _weightController,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9.]'),
                              ),
                            ],
                            validator: (v) {
                              final val = double.tryParse((v ?? '').trim());
                              if (val == null || val <= 0) {
                                return 'Enter weight > 0';
                              }
                              return null;
                            },
                            decoration: _inputDecoration('e.g. 420'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _FieldBox(
                          label: 'Farm Origin / Collective *',
                          child: TextFormField(
                            controller: _farmOriginController,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Farm origin is required'
                                : null,
                            decoration: _inputDecoration(
                              'e.g. Pollachi Organic Collective',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _FieldBox(
                          label: 'Farm Location',
                          child: TextFormField(
                            controller: _farmLocationController,
                            decoration: _inputDecoration('e.g. Pollachi'),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _FieldBox(
                          label: 'Cotton Variety *',
                          child: TextFormField(
                            controller: _varietyController,
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Cotton variety is required'
                                : null,
                            decoration: _inputDecoration('e.g. Suvin ELS'),
                          ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: _FieldBox(
                          label: 'Harvest Date',
                          child: InkWell(
                            onTap: _pickHarvestDate,
                            borderRadius: AppSpacing.roundedMd,
                            child: InputDecorator(
                              decoration: _inputDecoration('Select date'),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    _harvestDate != null
                                        ? DateFormat(
                                            'dd MMM yyyy',
                                          ).format(_harvestDate!)
                                        : 'Optional',
                                    style: AppTypography.bodySmall.copyWith(
                                      color: _harvestDate != null
                                          ? AppColors.textPrimary
                                          : AppColors.textTertiary,
                                    ),
                                  ),
                                  const Icon(
                                    Icons.calendar_today_outlined,
                                    size: 16,
                                    color: AppColors.textSecondary,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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
                        child: _FieldBox(
                          label: 'Certificate Code',
                          child: TextFormField(
                            controller: _certCodeController,
                            decoration: _inputDecoration(
                              'e.g. GOTS-IN-8841 (Optional)',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  AppFormDropdown<int?>(
                    label: 'Linked Catalog SKU (Optional)',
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
                    onChanged: (val) =>
                        setState(() => _selectedProductId = val),
                  ),
                  const SizedBox(height: 14),
                  _FieldBox(
                    label: 'Harvest Notes',
                    child: TextFormField(
                      controller: _notesController,
                      maxLines: 2,
                      decoration: _inputDecoration(
                        'Bale grade, moisture inspection, or transport reference...',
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
                            : const Text('Register Raw Lot'),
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

class _FieldBox extends StatelessWidget {
  final String label;
  final Widget child;

  const _FieldBox({required this.label, required this.child});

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
