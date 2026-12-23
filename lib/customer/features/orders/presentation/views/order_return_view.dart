import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:kkvcotton_admin_frontend/admin/features/orders/data/models/order_model.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_dropdown.dart';
import 'package:kkvcotton_admin_frontend/core/config/app_config.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/features/addresses/presentation/providers/saved_addresses_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/orders/presentation/views/my_orders_view.dart';
import 'package:kkvcotton_admin_frontend/customer/features/products/presentation/providers/products_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/widgets/customer_empty_state_card.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_spacing.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'order_lookup_helpers.dart';

const List<String> _defaultReplacementSizes = [
  'Single',
  'Queen (90×100")',
  'King (108×108")',
];

const List<String> _defaultReplacementShades = [
  'Natural Unbleached',
  'Warm Cream',
  'Oatmeal Beige',
];

const List<String> _returnReasons = [
  'Size / Dimensions too small for mattress',
  'Size / Dimensions larger than expected',
  'Shade slightly different from expectations',
  'Damaged or defective cotton weave',
  'Changed my mind / No longer needed',
];

class OrderReturnView extends ConsumerStatefulWidget {
  final String orderId;

  const OrderReturnView({super.key, required this.orderId});

  @override
  ConsumerState<OrderReturnView> createState() => _OrderReturnViewState();
}

class _OrderReturnViewState extends ConsumerState<OrderReturnView> {
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _windowDateFormat = DateFormat('dd MMM yyyy');

  final TextEditingController _noteController = TextEditingController();

  int _selectedItemIndex = 0;
  bool _isExchange = true;
  String _replacementSize = _defaultReplacementSizes.last;
  String _replacementShade = _defaultReplacementShades.first;
  String _reason = _returnReasons.first;
  String? _selectedPickupWindow;
  String? _pickedFileName;
  bool _submitting = false;

  late final List<String> _pickupWindows = _buildPickupWindows();

  static List<String> _buildPickupWindows() {
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final dayAfter = DateTime.now().add(const Duration(days: 2));
    return [
      'Tomorrow, ${_windowDateFormat.format(tomorrow)} · 10:00 AM – 2:00 PM',
      'Tomorrow, ${_windowDateFormat.format(tomorrow)} · 2:00 PM – 6:00 PM',
      '${_windowDateFormat.format(dayAfter)} · 10:00 AM – 2:00 PM',
    ];
  }

  @override
  void initState() {
    super.initState();
    _selectedPickupWindow = _pickupWindows.first;
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      withData: true,
    );
    if (result == null || result.files.isEmpty || !mounted) return;
    setState(() => _pickedFileName = result.files.first.name);
  }

  Future<void> _submitReturn(
    OrderModel order,
    OrderItemModel? selectedItem,
  ) async {
    setState(() => _submitting = true);
    await Future<void>.delayed(const Duration(milliseconds: 250));
    if (!mounted) return;
    setState(() => _submitting = false);

    final resolutionText = _isExchange
        ? 'Size / Shade Exchange ($_replacementSize, $_replacementShade)'
        : 'Full Refund (${CurrencyFormatter.format(selectedItem?.totalPrice ?? order.totalAmount)})';

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: AppSpacing.roundedXl,
        ),
        title: Text(
          'Return Request Scheduled',
          style: AppTypography.headlineSmall.copyWith(
            color: AppColors.deepCharcoal,
            fontWeight: FontWeight.w700,
          ),
        ),
        content: Text(
          'Your request for Order #${order.orderNumber} ($resolutionText) has been logged for pickup during ${_selectedPickupWindow ?? _pickupWindows.first}.',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.earthBrownDark,
              foregroundColor: AppColors.cottonWhite,
            ),
            child: const Text('Back to Order'),
          ),
        ],
      ),
    );

    if (mounted) {
      context.go('/my-orders/${order.id}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(customerMyOrdersProvider);
    final productsAsync =
        ref.watch(customerProductsProvider(const ProductFilterParams(size: 100)));
    final addresses = ref.watch(savedAddressesProvider);
    final isMobile = ResponsiveLayout.isMobile(context);

    final productById = buildCatalogProductMap(productsAsync.valueOrNull);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? AppSpacing.md : AppSpacing.xl,
          vertical: AppSpacing.xl,
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ordersAsync.when(
              loading: () => const SizedBox(
                height: 280,
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.earthBrown),
                ),
              ),
              error: (_, _) => CustomerEmptyStateCard(
                icon: Icons.cloud_off_outlined,
                title: 'Unable to load order',
                description:
                    'Please check your connection and retry loading return details.',
                primaryLabel: 'Retry',
                onPrimaryTap: () => ref.invalidate(customerMyOrdersProvider),
                secondaryLabel: 'Back to My Orders',
                onSecondaryTap: () => context.go('/my-orders'),
              ),
              data: (orders) {
                final order = findOrderByParam(orders, widget.orderId);
                if (order == null) {
                  return CustomerEmptyStateCard(
                    icon: Icons.assignment_return_outlined,
                    title: 'Order not found',
                    description:
                        'We could not locate order #${widget.orderId} for a return or exchange request.',
                    primaryLabel: 'Back to My Orders',
                    onPrimaryTap: () => context.go('/my-orders'),
                  );
                }

                final items = order.items;
                final safeIndex = items.isNotEmpty
                    ? _selectedItemIndex.clamp(0, items.length - 1)
                    : 0;
                final selectedItem =
                    items.isNotEmpty ? items[safeIndex] : null;
                final catalog = selectedItem != null
                    ? productById[selectedItem.productId]
                    : null;

                final sizeOptions =
                    (catalog != null && catalog.sizes.isNotEmpty)
                        ? catalog.sizes
                        : _defaultReplacementSizes;
                final shadeOptions =
                    (catalog != null && catalog.colours.isNotEmpty)
                        ? catalog.colours
                        : _defaultReplacementShades;

                final activeSize = sizeOptions.contains(_replacementSize)
                    ? _replacementSize
                    : sizeOptions.first;
                final activeShade = shadeOptions.contains(_replacementShade)
                    ? _replacementShade
                    : shadeOptions.first;

                final eligibleUntil =
                    order.orderDate.add(const Duration(days: 15));

                SavedAddressItem? defaultAddr;
                if (addresses.isNotEmpty) {
                  defaultAddr = addresses.firstWhere(
                    (a) => a.isDefault,
                    orElse: () => addresses.first,
                  );
                }

                final pickupTitle = defaultAddr != null
                    ? '${defaultAddr.recipientName} · ${defaultAddr.label}'
                    : (order.customerName ?? 'Customer Pickup Address');
                final pickupAddressLine = defaultAddr != null
                    ? defaultAddr.formattedAddress
                    : (order.shippingAddressSnapshot ??
                        'Address recorded with order.');

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Top Back & Eligibility Pill
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: AppSpacing.md,
                      runSpacing: AppSpacing.sm,
                      children: [
                        InkWell(
                          onTap: () => context.go('/my-orders/${order.id}'),
                          borderRadius: AppSpacing.roundedSm,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 4,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.arrow_back,
                                  size: 16,
                                  color: AppColors.textSecondary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  'Back to Order #${order.orderNumber}',
                                  style: AppTypography.labelMedium.copyWith(
                                    color: AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.successLight,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            'Eligible until ${_dateFormat.format(eligibleUntil)}',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.successDark,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    Text(
                      'Request Return or Exchange',
                      style: (isMobile
                              ? AppTypography.headlineLarge
                              : AppTypography.displayMedium)
                          .copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Select the item, choose an instant size/shade exchange or full refund, and schedule a free doorstep pickup.',
                      style: AppTypography.bodyMedium.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),

                    if (isMobile) ...[
                      _buildFormColumn(
                        order: order,
                        items: items,
                        safeIndex: safeIndex,
                        productById: productById,
                        selectedItem: selectedItem,
                        sizeOptions: sizeOptions,
                        shadeOptions: shadeOptions,
                        activeSize: activeSize,
                        activeShade: activeShade,
                        pickupTitle: pickupTitle,
                        pickupAddressLine: pickupAddressLine,
                        isMobile: isMobile,
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _buildSummaryCard(
                        order: order,
                        selectedItem: selectedItem,
                        catalog: catalog,
                        activeSize: activeSize,
                      ),
                    ] else
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            flex: 62,
                            child: _buildFormColumn(
                              order: order,
                              items: items,
                              safeIndex: safeIndex,
                              productById: productById,
                              selectedItem: selectedItem,
                              sizeOptions: sizeOptions,
                              shadeOptions: shadeOptions,
                              activeSize: activeSize,
                              activeShade: activeShade,
                              pickupTitle: pickupTitle,
                              pickupAddressLine: pickupAddressLine,
                              isMobile: isMobile,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.lg),
                          Expanded(
                            flex: 38,
                            child: _buildSummaryCard(
                              order: order,
                              selectedItem: selectedItem,
                              catalog: catalog,
                              activeSize: activeSize,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: AppSpacing.xl),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFormColumn({
    required OrderModel order,
    required List<OrderItemModel> items,
    required int safeIndex,
    required Map<int, CustomerProduct> productById,
    required OrderItemModel? selectedItem,
    required List<String> sizeOptions,
    required List<String> shadeOptions,
    required String activeSize,
    required String activeShade,
    required String pickupTitle,
    required String pickupAddressLine,
    required bool isMobile,
  }) {
    final selectedAmount =
        selectedItem?.totalPrice ?? order.totalAmount;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Select Item
        _SectionCard(
          title: '1. Select Item',
          child: items.isEmpty
              ? Text(
                  'Order #${order.orderNumber} (${CurrencyFormatter.format(order.totalAmount)})',
                  style: AppTypography.bodyMedium,
                )
              : Column(
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      _SelectableOrderItemCard(
                        item: items[i],
                        catalog: productById[items[i].productId],
                        selected: i == safeIndex,
                        onTap: () => setState(() => _selectedItemIndex = i),
                      ),
                      if (i < items.length - 1)
                        const SizedBox(height: AppSpacing.sm),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 2. Choose Exchange or Refund
        _SectionCard(
          title: '2. Choose Exchange or Refund',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isMobile) ...[
                _ResolutionOptionCard(
                  title: 'Exchange Size or Shade',
                  subtitle:
                      'Replacement dispatched immediately upon courier pickup.',
                  selected: _isExchange,
                  onTap: () => setState(() => _isExchange = true),
                ),
                const SizedBox(height: AppSpacing.sm),
                _ResolutionOptionCard(
                  title: 'Return for Refund',
                  subtitle:
                      '${CurrencyFormatter.format(selectedAmount)} credited back within 3–5 business days.',
                  selected: !_isExchange,
                  onTap: () => setState(() => _isExchange = false),
                ),
              ] else
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: _ResolutionOptionCard(
                          title: 'Exchange Size or Shade',
                          subtitle:
                              'Replacement dispatched immediately upon courier pickup.',
                          selected: _isExchange,
                          onTap: () => setState(() => _isExchange = true),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: _ResolutionOptionCard(
                          title: 'Return for Refund',
                          subtitle:
                              '${CurrencyFormatter.format(selectedAmount)} credited back within 3–5 business days.',
                          selected: !_isExchange,
                          onTap: () => setState(() => _isExchange = false),
                        ),
                      ),
                    ],
                  ),
                ),
              if (_isExchange) ...[
                const SizedBox(height: AppSpacing.md),
                if (isMobile) ...[
                  _LabeledDropdown(
                    label: 'Replacement Size',
                    value: activeSize,
                    options: sizeOptions,
                    onChanged: (v) {
                      if (v != null) setState(() => _replacementSize = v);
                    },
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  _LabeledDropdown(
                    label: 'Replacement Shade',
                    value: activeShade,
                    options: shadeOptions,
                    onChanged: (v) {
                      if (v != null) setState(() => _replacementShade = v);
                    },
                  ),
                ] else
                  Row(
                    children: [
                      Expanded(
                        child: _LabeledDropdown(
                          label: 'Replacement Size',
                          value: activeSize,
                          options: sizeOptions,
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _replacementSize = v);
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: _LabeledDropdown(
                          label: 'Replacement Shade',
                          value: activeShade,
                          options: shadeOptions,
                          onChanged: (v) {
                            if (v != null) {
                              setState(() => _replacementShade = v);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 3. Reason & Condition
        _SectionCard(
          title: '3. Reason & Condition',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _LabeledDropdown(
                label: 'Reason for Return / Exchange',
                value: _reason,
                options: _returnReasons,
                onChanged: (v) {
                  if (v != null) setState(() => _reason = v);
                },
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Additional Note (Optional)',
                style: AppTypography.labelSmall.copyWith(
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: _noteController,
                maxLines: 3,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.deepCharcoal,
                ),
                decoration: InputDecoration(
                  hintText:
                      'Share any helpful details for our Coimbatore quality team...',
                  hintStyle: AppTypography.bodySmall.copyWith(
                    color: AppColors.textTertiary,
                  ),
                  filled: true,
                  fillColor: AppColors.surface,
                  contentPadding: const EdgeInsets.all(AppSpacing.md),
                  border: const OutlineInputBorder(
                    borderRadius: AppSpacing.roundedMd,
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  enabledBorder: const OutlineInputBorder(
                    borderRadius: AppSpacing.roundedMd,
                    borderSide: BorderSide(color: AppColors.border),
                  ),
                  focusedBorder: const OutlineInputBorder(
                    borderRadius: AppSpacing.roundedMd,
                    borderSide: BorderSide(
                      color: AppColors.earthBrownDark,
                      width: 1.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.warmCream.withValues(alpha: 0.45),
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: const BoxDecoration(
                        color: AppColors.surface,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.camera_alt_outlined,
                        size: 18,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _pickedFileName != null
                                ? 'Selected: $_pickedFileName'
                                : 'Upload Item Photos (Optional)',
                            style: AppTypography.labelMedium.copyWith(
                              color: AppColors.deepCharcoal,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'JPG or PNG up to 5 MB · Required only for damaged items',
                            style: AppTypography.captionSmall.copyWith(
                              color: AppColors.textTertiary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    OutlinedButton(
                      onPressed: _pickPhoto,
                      style: OutlinedButton.styleFrom(
                        backgroundColor: AppColors.surface,
                        foregroundColor: AppColors.deepCharcoal,
                        side: const BorderSide(color: AppColors.border),
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.md,
                          vertical: 10,
                        ),
                        shape: const RoundedRectangleBorder(
                          borderRadius: AppSpacing.roundedMd,
                        ),
                      ),
                      child: Text(
                        _pickedFileName != null ? 'Change File' : 'Choose File',
                        style: AppTypography.labelSmall.copyWith(
                          color: AppColors.deepCharcoal,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),

        // 4. Doorstep Pickup
        _SectionCard(
          title: '4. Doorstep Pickup',
          trailing: InkWell(
            onTap: () => context.push('/addresses'),
            child: Text(
              'Change Address',
              style: AppTypography.labelSmall.copyWith(
                color: AppColors.earthBrownDark,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.warmCream.withValues(alpha: 0.5),
                  borderRadius: AppSpacing.roundedMd,
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.location_on_outlined,
                      size: 18,
                      color: AppColors.earthBrownDark,
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pickupTitle,
                            style: AppTypography.labelLarge.copyWith(
                              color: AppColors.deepCharcoal,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            pickupAddressLine,
                            style: AppTypography.bodySmall.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              _LabeledDropdown(
                label: 'Preferred Pickup Window',
                value: _selectedPickupWindow ?? _pickupWindows.first,
                options: _pickupWindows,
                onChanged: (v) {
                  if (v != null) setState(() => _selectedPickupWindow = v);
                },
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryCard({
    required OrderModel order,
    required OrderItemModel? selectedItem,
    required CustomerProduct? catalog,
    required String activeSize,
  }) {
    final itemValue = selectedItem?.totalPrice ?? order.totalAmount;
    final lotCode = catalog?.lotCode;
    final lotNote = (lotCode != null && lotCode.trim().isNotEmpty)
        ? 'Please keep the cotton piece unwashed with its woven Lot #${lotCode.trim()} tag intact for courier verification.'
        : 'Please keep the cotton piece unwashed with its original woven tag intact for courier verification.';

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedXl,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Request Summary',
            style: AppTypography.headlineSmall.copyWith(
              color: AppColors.deepCharcoal,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _SummaryMetricRow('Order ID', '#${order.orderNumber}'),
          _SummaryMetricRow(
            'Resolution',
            _isExchange ? 'Exchange ($activeSize)' : 'Full Refund',
          ),
          const _SummaryMetricRow(
            'Reverse Pickup',
            'Free',
            accent: true,
          ),
          const Divider(height: AppSpacing.lg, color: AppColors.divider),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Item Value',
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                CurrencyFormatter.format(itemValue),
                style: AppTypography.headlineSmall.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: AppColors.warmCream.withValues(alpha: 0.55),
              borderRadius: AppSpacing.roundedMd,
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.info_outline,
                  size: 16,
                  color: AppColors.earthBrownDark,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    lotNote,
                    style: AppTypography.captionSmall.copyWith(
                      color: AppColors.textSecondary,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 44,
            child: ElevatedButton(
              onPressed:
                  _submitting ? null : () => _submitReturn(order, selectedItem),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.earthBrownDark,
                foregroundColor: AppColors.cottonWhite,
                elevation: 0,
                shape: const RoundedRectangleBorder(
                  borderRadius: AppSpacing.roundedMd,
                ),
              ),
              child: Text(
                _submitting ? 'Submitting...' : 'Submit Return Request',
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.cottonWhite,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final Widget child;

  const _SectionCard({
    required this.title,
    this.trailing,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: AppSpacing.roundedLg,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: AppTypography.titleLarge.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}

class _SelectableOrderItemCard extends StatelessWidget {
  final OrderItemModel item;
  final CustomerProduct? catalog;
  final bool selected;
  final VoidCallback onTap;

  const _SelectableOrderItemCard({
    required this.item,
    required this.catalog,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final imageUrl = catalog?.primaryImageUrl ?? '';
    final lotCode = catalog?.lotCode;
    final metaParts = <String>[
      if (item.attributes != null && item.attributes!.trim().isNotEmpty)
        item.attributes!.trim(),
      if (lotCode != null && lotCode.trim().isNotEmpty)
        'Lot #${lotCode.trim()}',
    ];

    return Material(
      color: selected
          ? AppColors.warmCream.withValues(alpha: 0.55)
          : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.roundedMd,
        side: BorderSide(
          color: selected ? AppColors.earthBrownDark : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            children: [
              Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 18,
                color: selected
                    ? AppColors.earthBrownDark
                    : AppColors.textTertiary,
              ),
              const SizedBox(width: AppSpacing.md),
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.warmCream,
                  borderRadius: AppSpacing.roundedSm,
                ),
                clipBehavior: Clip.antiAlias,
                child: imageUrl.isNotEmpty
                    ? Image.network(
                        AppConfig.resolveMediaUrl(imageUrl),
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(
                          Icons.spa_outlined,
                          color: AppColors.earthBrown,
                        ),
                      )
                    : const Icon(
                        Icons.spa_outlined,
                        color: AppColors.earthBrown,
                      ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productName,
                      style: AppTypography.titleMedium.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (metaParts.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        metaParts.join(' · '),
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Text(
                CurrencyFormatter.format(item.totalPrice),
                style: AppTypography.titleMedium.copyWith(
                  color: AppColors.deepCharcoal,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResolutionOptionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  const _ResolutionOptionCard({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected
          ? AppColors.warmCream.withValues(alpha: 0.55)
          : AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: AppSpacing.roundedMd,
        side: BorderSide(
          color: selected ? AppColors.earthBrownDark : AppColors.border,
          width: selected ? 1.5 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
                size: 18,
                color: selected
                    ? AppColors.earthBrownDark
                    : AppColors.textTertiary,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleSmall.copyWith(
                        color: AppColors.deepCharcoal,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: AppTypography.captionSmall.copyWith(
                        color: AppColors.textSecondary,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LabeledDropdown extends StatelessWidget {
  final String label;
  final String value;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  const _LabeledDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppTypography.labelSmall.copyWith(
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 6),
        AppDropdown<String>(
          value: value,
          isExpanded: true,
          height: 42,
          items: options
              .map(
                (o) => DropdownMenuItem<String>(
                  value: o,
                  child: Text(o),
                ),
              )
              .toList(),
          onChanged: onChanged,
        ),
      ],
    );
  }
}

class _SummaryMetricRow extends StatelessWidget {
  final String label;
  final String value;
  final bool accent;

  const _SummaryMetricRow(
    this.label,
    this.value, {
    this.accent = false,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: AppTypography.bodySmall.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          Text(
            value,
            style: AppTypography.bodySmall.copyWith(
              color: accent ? AppColors.success : AppColors.deepCharcoal,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
