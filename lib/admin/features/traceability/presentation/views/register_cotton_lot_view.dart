import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/auth/presentation/providers/auth_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/data/models/traceability_model.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/providers/traceability_provider.dart';
import 'package:kkvcotton_admin_frontend/admin/features/traceability/presentation/views/traceability_media_uploader.dart';
import 'package:kkvcotton_admin_frontend/common/components/admin_layout.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_text_field.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class RegisterCottonLotView extends ConsumerStatefulWidget {
  const RegisterCottonLotView({super.key});

  @override
  ConsumerState<RegisterCottonLotView> createState() =>
      _RegisterCottonLotViewState();
}

class _RegisterCottonLotViewState extends ConsumerState<RegisterCottonLotView> {
  final _formKey = GlobalKey<FormState>();

  final _lotCodeController = TextEditingController();
  final _farmOriginController = TextEditingController();
  final _regionController = TextEditingController();
  final _rawWeightController = TextEditingController();
  final _stapleLengthController = TextEditingController();
  final _moistureController = TextEditingController();
  final _certCodeController = TextEditingController();

  DateTime? _harvestDate;
  String _cottonVariety = 'Suvin Extra-Long Staple';
  String _certificationStandard = 'GOTS';
  List<TraceabilityMediaItemModel> _attachedMedia = [];
  bool _isSubmitting = false;

  static final DateFormat _dateFormat = DateFormat('dd-MM-yyyy');

  static const List<String> _varieties = [
    'Suvin Extra-Long Staple',
    'Kala Cotton',
    'MCU-5 Cotton',
    'Organic Combed',
    'Shankar-6',
    'Desi Organic',
  ];

  static const List<Map<String, String>> _standards = [
    {'value': 'GOTS', 'label': 'GOTS (Global Organic Textile Standard)'},
    {'value': 'OEKO_TEX', 'label': 'OEKO-TEX Standard 100'},
    {'value': 'FAIR_TRADE', 'label': 'Fair Trade Certified'},
    {'value': 'AUDIT_PENDING', 'label': 'Audit Pending'},
  ];

  @override
  void dispose() {
    _lotCodeController.dispose();
    _farmOriginController.dispose();
    _regionController.dispose();
    _rawWeightController.dispose();
    _stapleLengthController.dispose();
    _moistureController.dispose();
    _certCodeController.dispose();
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

    final weight = double.tryParse(_rawWeightController.text.trim()) ?? 0;
    if (weight <= 0) return;

    final staple = double.tryParse(_stapleLengthController.text.trim());
    final moisture = double.tryParse(_moistureController.text.trim());

    setState(() => _isSubmitting = true);
    try {
      final payload = <String, dynamic>{
        if (_lotCodeController.text.trim().isNotEmpty)
          'lotCode': _lotCodeController.text.trim().toUpperCase(),
        'farmOrigin': _farmOriginController.text.trim(),
        if (_regionController.text.trim().isNotEmpty)
          'farmLocation': _regionController.text.trim(),
        'cottonVariety': _cottonVariety,
        'rawWeightKg': weight,
        if (staple != null) 'stapleLengthMm': staple,
        if (moisture != null) 'moisturePercent': moisture,
        'certificationType': _certificationStandard,
        if (_certCodeController.text.trim().isNotEmpty)
          'certificationCode': _certCodeController.text.trim(),
        if (_harvestDate != null)
          'harvestDate': DateFormat('yyyy-MM-dd').format(_harvestDate!),
        if (_attachedMedia.isNotEmpty)
          'media': _attachedMedia.map((m) => m.toJson()).toList(),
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
        context.go('/admin/traceability');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Failed to register raw lot: $e'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authNotifierProvider);

    return AdminLayout(
      title: 'Register Raw Cotton Lot',
      subtitle:
          'Log farm origin, fiber grade, and organic certification before entering the ginning and spinning pipeline.',
      breadcrumbs: const ['Traceability', 'Register Raw Cotton Lot'],
      backLabel: 'Back to Traceability',
      onBack: () => context.go('/admin/traceability'),
      topRightLabel: 'Stage 1 · Raw Intake',
      adminName: authState.admin?.fullName ?? 'Administrator',
      adminRole: authState.isSuperAdmin ? 'Super Admin' : 'Staff Admin',
      isSuperAdmin: authState.isSuperAdmin,
      onLogout: () => ref.read(authNotifierProvider.notifier).logout(),
      child: Form(
        key: _formKey,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final isTwoCol = constraints.maxWidth >= 880;
            final leftColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildOriginCard(isTwoCol),
                const SizedBox(height: AppSpacing.md),
                _buildFiberMetricsCard(isTwoCol),
                const SizedBox(height: AppSpacing.md),
                TraceabilityMediaUploaderCard(
                  title: 'Field Media (Images & Video)',
                  subtitle:
                      'Attach harvest field photos and a short cotton bale inspection video for customer QR passport verification.',
                  photosTitle: 'Upload Harvest Photos',
                  photosSubtitle: 'JPG, PNG, WebP · Up to 5 photos',
                  photoBadgeText: 'Verified',
                  videoTitle: 'Upload Verification Video',
                  videoSubtitle: 'MP4, WebM · Max 60s / 50 MB',
                  items: _attachedMedia,
                  onChanged: (next) => setState(() => _attachedMedia = next),
                  onUpload: (bytes, name) => ref
                      .read(traceabilityRepositoryProvider)
                      .uploadTraceabilityMedia(bytes, name),
                ),
              ],
            );
            final rightColumn = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildCertificationCard(),
                const SizedBox(height: AppSpacing.md),
                _buildActions(context),
              ],
            );

            if (isTwoCol) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 2, child: leftColumn),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(flex: 1, child: rightColumn),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                leftColumn,
                const SizedBox(height: AppSpacing.md),
                rightColumn,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildCard({required String title, required Widget child}) {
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
            title,
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 18),
          child,
        ],
      ),
    );
  }

  Widget _buildOriginCard(bool isTwoCol) {
    final lotCodeField = _LabeledField(
      label: 'Lot Code',
      child: TextFormField(
        controller: _lotCodeController,
        decoration: _fieldDecoration('e.g. LOT-2026-CB08'),
      ),
    );

    final harvestDateField = _LabeledField(
      label: 'Harvest Date',
      child: InkWell(
        onTap: _pickHarvestDate,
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
            _harvestDate != null
                ? _dateFormat.format(_harvestDate!)
                : 'Select harvest date',
            style: AppTypography.bodySmall.copyWith(
              color: _harvestDate != null
                  ? AppColors.textPrimary
                  : AppColors.textTertiary,
            ),
          ),
        ),
      ),
    );

    final farmOriginField = _LabeledField(
      label: 'Farm / FPO Collective',
      child: TextFormField(
        controller: _farmOriginController,
        validator: (v) => (v == null || v.trim().isEmpty)
            ? 'Farm / FPO Collective is required'
            : null,
        decoration: _fieldDecoration('e.g. Pollachi Organic Cotton Collective'),
      ),
    );

    final varietyField = AppFormDropdown<String>(
      label: 'Cotton Variety',
      hint: 'Select cotton variety',
      value: _cottonVariety,
      items: [
        for (final v in _varieties)
          DropdownMenuItem<String>(
            value: v,
            child: Text(v, overflow: TextOverflow.ellipsis),
          ),
      ],
      onChanged: (val) {
        if (val != null) setState(() => _cottonVariety = val);
      },
    );

    final regionField = _LabeledField(
      label: 'Region / District',
      child: TextFormField(
        controller: _regionController,
        decoration: _fieldDecoration('e.g. Coimbatore, Tamil Nadu'),
      ),
    );

    return _buildCard(
      title: 'Farm & Harvest Origin',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isTwoCol)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: lotCodeField),
                const SizedBox(width: 14),
                Expanded(child: harvestDateField),
              ],
            )
          else ...[
            lotCodeField,
            const SizedBox(height: 16),
            harvestDateField,
          ],
          const SizedBox(height: 16),
          farmOriginField,
          const SizedBox(height: 16),
          if (isTwoCol)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: varietyField),
                const SizedBox(width: 14),
                Expanded(child: regionField),
              ],
            )
          else ...[
            varietyField,
            const SizedBox(height: 16),
            regionField,
          ],
        ],
      ),
    );
  }

  Widget _buildFiberMetricsCard(bool isTwoCol) {
    final weightField = _LabeledField(
      label: 'Raw Weight (kg)',
      child: TextFormField(
        controller: _rawWeightController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
        ],
        validator: (v) {
          final parsed = double.tryParse((v ?? '').trim());
          if (parsed == null || parsed <= 0) {
            return 'Enter weight > 0';
          }
          return null;
        },
        decoration: _fieldDecoration('e.g. 480'),
      ),
    );

    final stapleField = _LabeledField(
      label: 'Staple Length (mm)',
      child: TextFormField(
        controller: _stapleLengthController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
        ],
        decoration: _fieldDecoration('e.g. 36.5'),
      ),
    );

    final moistureField = _LabeledField(
      label: 'Moisture (%)',
      child: TextFormField(
        controller: _moistureController,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
        ],
        decoration: _fieldDecoration('e.g. 7.2'),
      ),
    );

    return _buildCard(
      title: 'Raw Fiber Metrics',
      child: isTwoCol
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: weightField),
                const SizedBox(width: 14),
                Expanded(child: stapleField),
                const SizedBox(width: 14),
                Expanded(child: moistureField),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                weightField,
                const SizedBox(height: 14),
                stapleField,
                const SizedBox(height: 14),
                moistureField,
              ],
            ),
    );
  }

  Widget _buildCertificationCard() {
    return _buildCard(
      title: 'Certification',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppFormDropdown<String>(
            label: 'Standard',
            hint: 'Select standard',
            value: _certificationStandard,
            items: [
              for (final std in _standards)
                DropdownMenuItem<String>(
                  value: std['value'],
                  child: Text(std['label']!, overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (val) {
              if (val != null) setState(() => _certificationStandard = val);
            },
          ),
          const SizedBox(height: 16),
          _LabeledField(
            label: 'Certificate Number',
            child: TextFormField(
              controller: _certCodeController,
              decoration: _fieldDecoration('e.g. GOTS-IN-8920'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ElevatedButton(
          onPressed: _isSubmitting ? null : _submit,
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
              : const Text('Register Raw Lot'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _isSubmitting
              ? null
              : () => context.go('/admin/traceability'),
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
