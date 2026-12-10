import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/home/data/customer_catalog_repository.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';

class TraceabilityView extends ConsumerStatefulWidget {
  const TraceabilityView({super.key});

  @override
  ConsumerState<TraceabilityView> createState() => _TraceabilityViewState();
}

class _TraceabilityViewState extends ConsumerState<TraceabilityView> {
  final TextEditingController _lookupController = TextEditingController();
  bool _isSearching = false;
  String? _searchError;
  List<CustomerProduct>? _matchedProducts;

  @override
  void dispose() {
    _lookupController.dispose();
    super.dispose();
  }

  Future<void> _lookupProduct() async {
    final query = _lookupController.text.trim();
    if (query.isEmpty) {
      setState(() {
        _searchError = 'Enter a product name or SKU (e.g. KKV-COT) to inspect weave details.';
        _matchedProducts = null;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _searchError = null;
    });

    try {
      final results = await ref
          .read(customerCatalogRepositoryProvider)
          .getProducts(search: query, size: 5);
      if (!mounted) return;
      setState(() {
        _matchedProducts = results;
        _isSearching = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _searchError = 'Unable to fetch catalog traceability right now. Please try again.';
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return CustomerScaffold(
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildHeroSection(isMobile),
          ResponsiveContainer(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 16 : 24,
              vertical: 32,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSkuLookupSection(isMobile),
                const SizedBox(height: 40),
                _buildJourneySection(isMobile),
                const SizedBox(height: 40),
                _buildStandardsSection(isMobile),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroSection(bool isMobile) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 32 : 48,
        horizontal: isMobile ? 16 : 24,
      ),
      decoration: const BoxDecoration(
        color: AppColors.warmCream,
        border: Border(
          bottom: BorderSide(color: AppColors.borderSubtle),
        ),
      ),
      child: ResponsiveContainer(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.naturalBeige,
                borderRadius: AppDimensions.borderRadiusSmall,
              ),
              child: Text(
                'FARM TO LOOM TRANSPARENCY',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w800,
                  fontSize: 10,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Cotton & Handloom Traceability',
              style: (isMobile
                      ? AppTypography.headlineMedium
                      : AppTypography.displaySmall)
                  .copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.deepCharcoal,
              ),
            ),
            const SizedBox(height: 10),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: Text(
                'Every KKV Cotton saree, dhoti, and textile is crafted with verifiable provenance—from sustainably grown Indian cotton bolls and combed yarn counts to Tamil Nadu master weaver clusters.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSkuLookupSection(bool isMobile) {
    return Container(
      padding: EdgeInsets.all(isMobile ? 20 : 28),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.qr_code_scanner, color: AppColors.earthBrown, size: 22),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Verify Fabric & Weave Specifications',
                  style: AppTypography.titleLarge.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepCharcoal,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Look up any KKV Cotton garment by product name or SKU to inspect its cotton composition, weave method, and thread count.',
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          if (isMobile) ...[
            TextField(
              controller: _lookupController,
              onSubmitted: (_) => _lookupProduct(),
              decoration: _lookupInputDecoration(),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: _buildLookupButton(),
            ),
          ] else
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _lookupController,
                    onSubmitted: (_) => _lookupProduct(),
                    decoration: _lookupInputDecoration(),
                  ),
                ),
                const SizedBox(width: 12),
                _buildLookupButton(),
              ],
            ),
          if (_searchError != null) ...[
            const SizedBox(height: 12),
            Text(
              _searchError!,
              style: AppTypography.bodySmall.copyWith(color: AppColors.error),
            ),
          ],
          if (_matchedProducts != null) ...[
            const SizedBox(height: 20),
            if (_matchedProducts!.isEmpty)
              Text(
                'No matching active products found for "${_lookupController.text.trim()}".',
                style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
              )
            else
              Column(
                children: _matchedProducts!
                    .map((product) => _buildProductTraceCard(product))
                    .toList(),
              ),
          ],
        ],
      ),
    );
  }

  InputDecoration _lookupInputDecoration() {
    return InputDecoration(
      hintText: 'Enter product name or SKU (e.g. Cotton Saree, Dhoti, KKV...)',
      hintStyle: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
      prefixIcon: const Icon(Icons.search, color: AppColors.textTertiary, size: 20),
      filled: true,
      fillColor: AppColors.warmCream.withValues(alpha: 0.45),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: AppDimensions.borderRadiusMedium,
        borderSide: const BorderSide(color: AppColors.borderSubtle),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppDimensions.borderRadiusMedium,
        borderSide: const BorderSide(color: AppColors.borderSubtle),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppDimensions.borderRadiusMedium,
        borderSide: const BorderSide(color: AppColors.earthBrown),
      ),
    );
  }

  Widget _buildLookupButton() {
    return ElevatedButton.icon(
      onPressed: _isSearching ? null : _lookupProduct,
      icon: _isSearching
          ? const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            )
          : const Icon(Icons.verified_outlined, size: 18),
      label: Text(_isSearching ? 'Checking...' : 'Check Provenance'),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.deepCharcoal,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.borderRadiusMedium,
        ),
      ),
    );
  }

  Widget _buildProductTraceCard(CustomerProduct product) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.cottonWhite,
        borderRadius: AppDimensions.borderRadiusMedium,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppDimensions.borderRadiusSmall,
            ),
            child: const Icon(Icons.spa, color: AppColors.earthBrown, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  product.name,
                  style: AppTypography.titleSmall.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepCharcoal,
                  ),
                ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _buildSpecChip('SKU: ${product.sku}'),
                    _buildSpecChip(product.fabricComposition),
                    if (product.weaveType != null && product.weaveType!.isNotEmpty)
                      _buildSpecChip(product.weaveType!),
                    if (product.threadCount != null)
                      _buildSpecChip('${product.threadCount}s Yarn Count'),
                  ],
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: () => context.push('/products/${product.slug}'),
            child: const Text(
              'View',
              style: TextStyle(
                color: AppColors.earthBrown,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpecChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.warmCream,
        borderRadius: AppDimensions.borderRadiusSmall,
      ),
      child: Text(
        label,
        style: AppTypography.bodySmall.copyWith(
          color: AppColors.deepCharcoal,
          fontWeight: FontWeight.w600,
          fontSize: 11,
        ),
      ),
    );
  }

  Widget _buildJourneySection(bool isMobile) {
    const stages = [
      _TraceStage(
        step: '01',
        title: 'Ethical Cotton Harvest',
        location: 'Deccan & Tamil Nadu Cotton Belts',
        description:
            'Long-staple raw cotton is sourced from vetted smallholder farms without harsh synthetic defoliants, preserving natural fiber strength and softness.',
        icon: Icons.eco_outlined,
      ),
      _TraceStage(
        step: '02',
        title: 'Combing & Precision Spinning',
        location: 'Regional Spinning Mills',
        description:
            'Cotton fibers are combed to remove short impurities and spun into fine 60s–80s count yarns for breathable, lightweight drape.',
        icon: Icons.grain,
      ),
      _TraceStage(
        step: '03',
        title: 'Skin-Safe Dyeing & Sizing',
        location: 'Eco-Compliant Dye Houses',
        description:
            'Yarns are vat-dyed using AZO-free pigments and sized with traditional natural rice starch instead of synthetic stiffeners.',
        icon: Icons.water_drop_outlined,
      ),
      _TraceStage(
        step: '04',
        title: 'Master Handloom Weaving',
        location: 'Madurai, Chettinad & Salem Clusters',
        description:
            'Artisan weavers craft each warp and weft on traditional pit and frame looms, ensuring signature borders, balanced tension, and heirloom durability.',
        icon: Icons.handshake_outlined,
      ),
      _TraceStage(
        step: '05',
        title: 'Inspection & Direct Dispatch',
        location: 'KKV Cotton Quality Hub',
        description:
            'Every piece undergoes thread-count verification, weave inspection, and breathable cotton muslin packaging before direct dispatch.',
        icon: Icons.verified_outlined,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'SUPPLY CHAIN JOURNEY',
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.earthBrown,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Five Stages From Field to Wardrobe',
          style: (isMobile
                  ? AppTypography.headlineSmall
                  : AppTypography.headlineMedium)
              .copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.deepCharcoal,
          ),
        ),
        const SizedBox(height: 20),
        ...stages.map((stage) => _buildStageCard(stage, isMobile)),
      ],
    );
  }

  Widget _buildStageCard(_TraceStage stage, bool isMobile) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: EdgeInsets.all(isMobile ? 16 : 20),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.warmCream,
              borderRadius: AppDimensions.borderRadiusMedium,
            ),
            child: Icon(stage.icon, color: AppColors.earthBrown, size: 22),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'STAGE ${stage.step}',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.earthBrown,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Text(
                      '• ${stage.location}',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  stage.title,
                  style: AppTypography.titleMedium.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.deepCharcoal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  stage.description,
                  style: AppTypography.bodyMedium.copyWith(
                    color: AppColors.textSecondary,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStandardsSection(bool isMobile) {
    final cards = [
      _buildPillarCard(
        icon: Icons.verified_user_outlined,
        title: '100% Pure Cotton Guarantee',
        description:
            'Zero polyester blending. Every garment is verified for pure combed cotton fiber integrity.',
      ),
      _buildPillarCard(
        icon: Icons.groups_outlined,
        title: 'Fair Weaver Compensation',
        description:
            'Direct partnerships with Tamil Nadu weaving cooperatives ensure transparent, dignified wages.',
      ),
      _buildPillarCard(
        icon: Icons.spa_outlined,
        title: 'Low-Impact Craftsmanship',
        description:
            'Handlooms consume zero grid electricity during weaving and use AZO-free, skin-gentle dyes.',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'OUR COMMITMENT',
          style: AppTypography.bodySmall.copyWith(
            color: AppColors.earthBrown,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Traceability & Quality Pillars',
          style: AppTypography.titleLarge.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.deepCharcoal,
          ),
        ),
        const SizedBox(height: 16),
        if (isMobile)
          Column(
            children: cards
                .map((card) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: card,
                    ))
                .toList(),
          )
        else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 16),
              Expanded(child: cards[1]),
              const SizedBox(width: 16),
              Expanded(child: cards[2]),
            ],
          ),
      ],
    );
  }

  Widget _buildPillarCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.warmCream.withValues(alpha: 0.45),
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.earthBrown, size: 26),
          const SizedBox(height: 12),
          Text(
            title,
            style: AppTypography.titleSmall.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
              height: 1.5,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

class _TraceStage {
  final String step;
  final String title;
  final String location;
  final String description;
  final IconData icon;

  const _TraceStage({
    required this.step,
    required this.title,
    required this.location,
    required this.description,
    required this.icon,
  });
}
