import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/constants/api_endpoints.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';
import 'package:kkvcotton_admin_frontend/customer/core/network/customer_api_client.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/providers/cart_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/authentication/presentation/providers/customer_auth_provider.dart';
import 'package:kkvcotton_admin_frontend/customer/features/orders/presentation/views/my_orders_view.dart';

class CheckoutView extends ConsumerStatefulWidget {
  const CheckoutView({super.key});

  @override
  ConsumerState<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends ConsumerState<CheckoutView> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _address1Controller = TextEditingController();
  final _address2Controller = TextEditingController();
  final _cityController = TextEditingController(text: 'Chennai');
  final _stateController = TextEditingController(text: 'Tamil Nadu');
  final _postalCodeController = TextEditingController();
  final _phoneController = TextEditingController();

  String _paymentMethod = 'RAZORPAY'; // 'RAZORPAY' or 'COD'
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    final auth = ref.read(customerAuthProvider);
    if (auth.customerName != null) _nameController.text = auth.customerName!;
    if (auth.customerPhone != null && auth.customerPhone!.isNotEmpty) {
      final digits = auth.customerPhone!.replaceAll(RegExp(r'\D'), '');
      _phoneController.text =
          digits.length > 10 ? digits.substring(digits.length - 10) : digits;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _postalCodeController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _processOrder() async {
    if (!_formKey.currentState!.validate()) return;

    final cart = ref.read(cartProvider);
    if (cart.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Your bag is empty!')),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      final auth = ref.read(customerAuthProvider);
      final client = ref.read(customerApiClientProvider);
      final cleanPhone = _phoneController.text.replaceAll(RegExp(r'\D'), '');

      final payload = <String, dynamic>{
        'fullName': _nameController.text.trim(),
        if (auth.customerEmail != null && auth.customerEmail!.trim().isNotEmpty)
          'email': auth.customerEmail!.trim(),
        'phoneNumber': cleanPhone,
        'addressLine1': _address1Controller.text.trim(),
        if (_address2Controller.text.trim().isNotEmpty)
          'addressLine2': _address2Controller.text.trim(),
        'city': _cityController.text.trim(),
        'state': _stateController.text.trim(),
        'postalCode': _postalCodeController.text.trim(),
        'country': 'India',
        'paymentMethod': _paymentMethod,
        'items': cart.items
            .map((item) => {
                  'productId': item.productId,
                  'quantity': item.quantity,
                })
            .toList(),
      };

      final response = await client.post<Map<String, dynamic>>(
        ApiEndpoints.customerOrders,
        data: payload,
        fromJson: (json) => json as Map<String, dynamic>,
      );

      if (!response.success || response.data == null) {
        if (mounted) {
          setState(() => _isSubmitting = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              backgroundColor: AppColors.error,
              content: Text(
                response.message ?? 'Could not place order. Please try again.',
              ),
            ),
          );
        }
        return;
      }

      final orderNumber = response.data!['orderNumber']?.toString() ??
          'ORD-${response.data!['id'] ?? ''}';
      final paidTotal = (response.data!['totalAmount'] as num?)?.toDouble() ??
          cart.total;

      ref.read(cartProvider.notifier).clearCart();
      ref.invalidate(customerMyOrdersProvider);

      if (mounted) {
        setState(() => _isSubmitting = false);
        context.go(
          '/payment/result?orderId=$orderNumber&status=success&paymentMethod=$_paymentMethod&amount=${paidTotal.toStringAsFixed(2)}',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppColors.error,
            content: Text('Order placement failed: $e'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = ref.watch(cartProvider);
    final isDesktop = ResponsiveLayout.isDesktop(context);
    final isMobile = ResponsiveLayout.isMobile(context);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 24,
          vertical: 24,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'SECURE ORDER PLACEMENT',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.earthBrown,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                'Checkout & Delivery Address',
                style: (isMobile
                        ? AppTypography.headlineSmall
                        : AppTypography.headlineMedium)
                    .copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepCharcoal,
                ),
              ),
              const SizedBox(height: 24),

              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Left: Delivery Address & Payment Method (60%)
                    Expanded(
                      flex: 60,
                      child: Column(
                        children: [
                          _buildAddressForm(),
                          const SizedBox(height: 24),
                          _buildPaymentSelection(),
                        ],
                      ),
                    ),
                    const SizedBox(width: 32),

                    // Right: Order Review & Total (40%)
                    Expanded(
                      flex: 40,
                      child: _buildReviewCard(cart),
                    ),
                  ],
                )
              else ...[
                _buildAddressForm(),
                const SizedBox(height: 24),
                _buildPaymentSelection(),
                const SizedBox(height: 24),
                _buildReviewCard(cart),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAddressForm() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.local_shipping_outlined, color: AppColors.earthBrown),
              const SizedBox(width: 10),
              Text(
                '1. Shipping Address',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepCharcoal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Full Name
          TextFormField(
            controller: _nameController,
            decoration: const InputDecoration(
              labelText: 'Full Name *',
              border: OutlineInputBorder(),
            ),
            validator: (v) => FormValidators.required(v, 'Full Name'),
          ),
          const SizedBox(height: 16),

          // Phone Number
          TextFormField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
              labelText: 'Contact Phone Number (10 digits) *',
              prefixText: '+91 ',
              border: OutlineInputBorder(),
            ),
            validator: FormValidators.phone,
          ),
          const SizedBox(height: 16),

          // Address Line 1
          TextFormField(
            controller: _address1Controller,
            decoration: const InputDecoration(
              labelText: 'Flat, House No., Building, Street *',
              border: OutlineInputBorder(),
            ),
            validator: (v) => FormValidators.required(v, 'Street Address'),
          ),
          const SizedBox(height: 16),

          // Address Line 2
          TextFormField(
            controller: _address2Controller,
            decoration: const InputDecoration(
              labelText: 'Area, Colony, Landmark (Optional)',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),

          // City & State
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  controller: _cityController,
                  decoration: const InputDecoration(
                    labelText: 'City *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => FormValidators.required(v, 'City'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextFormField(
                  controller: _stateController,
                  decoration: const InputDecoration(
                    labelText: 'State *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) => FormValidators.required(v, 'State'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Postal Code
          TextFormField(
            controller: _postalCodeController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'PIN Code (6 digits) *',
              border: OutlineInputBorder(),
            ),
            validator: (v) {
              if (v == null || v.trim().length != 6) {
                return 'Please enter a valid 6-digit PIN code';
              }
              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentSelection() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.payment, color: AppColors.earthBrown),
              const SizedBox(width: 10),
              Text(
                '2. Payment Method',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepCharcoal,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Razorpay Option
          InkWell(
            onTap: () => setState(() => _paymentMethod = 'RAZORPAY'),
            borderRadius: AppDimensions.borderRadiusMedium,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _paymentMethod == 'RAZORPAY'
                    ? AppColors.warmCream.withValues(alpha: 0.5)
                    : Colors.transparent,
                borderRadius: AppDimensions.borderRadiusMedium,
                border: Border.all(
                  color: _paymentMethod == 'RAZORPAY'
                      ? AppColors.earthBrown
                      : AppColors.borderSubtle,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _paymentMethod == 'RAZORPAY'
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _paymentMethod == 'RAZORPAY'
                        ? AppColors.earthBrown
                        : AppColors.textTertiary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              'Online Payment (UPI, Cards, Netbanking)',
                              style: AppTypography.titleSmall.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: Colors.blue.shade200),
                              ),
                              child: Text(
                                'Razorpay Secure',
                                style: TextStyle(
                                  color: Colors.blue.shade800,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Instant confirmation, 100% encrypted transaction',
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
          ),

          const SizedBox(height: 12),

          // COD Option
          InkWell(
            onTap: () => setState(() => _paymentMethod = 'COD'),
            borderRadius: AppDimensions.borderRadiusMedium,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _paymentMethod == 'COD'
                    ? AppColors.warmCream.withValues(alpha: 0.5)
                    : Colors.transparent,
                borderRadius: AppDimensions.borderRadiusMedium,
                border: Border.all(
                  color: _paymentMethod == 'COD'
                      ? AppColors.earthBrown
                      : AppColors.borderSubtle,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    _paymentMethod == 'COD'
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: _paymentMethod == 'COD'
                        ? AppColors.earthBrown
                        : AppColors.textTertiary,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Cash on Delivery (COD)',
                          style: AppTypography.titleSmall.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'Pay with cash or UPI at the doorstep upon arrival',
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
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard(CartState cart) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.surfaceCard,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Order Review',
            style: AppTypography.titleLarge.copyWith(
              fontWeight: FontWeight.w800,
              color: AppColors.deepCharcoal,
            ),
          ),
          const SizedBox(height: 16),

          ...cart.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      '${item.quantity}x ${item.name}',
                      style: AppTypography.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    CurrencyFormatter.format(item.totalPrice),
                    style: AppTypography.bodySmall.copyWith(
                      fontWeight: FontWeight.w700,
                      color: AppColors.deepCharcoal,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const Divider(color: AppColors.borderSubtle),
          const SizedBox(height: 10),

          _buildRow('Subtotal', CurrencyFormatter.format(cart.subtotal)),
          if (cart.discountAmount > 0)
            _buildRow('Discount', '- ${CurrencyFormatter.format(cart.discountAmount)}', isGreen: true),
          _buildRow(
            'Shipping',
            cart.shippingFee == 0 ? 'FREE' : CurrencyFormatter.format(cart.shippingFee),
            isGreen: cart.shippingFee == 0,
          ),
          _buildRow('GST (5%)', CurrencyFormatter.format(cart.estimatedTax)),

          const Divider(color: AppColors.borderSubtle),
          const SizedBox(height: 10),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Grand Total',
                style: AppTypography.titleMedium.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                CurrencyFormatter.format(cart.total),
                style: AppTypography.headlineSmall.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.deepCharcoal,
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting ? null : _processOrder,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.earthBrown,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusMedium,
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                  : Text(
                      _paymentMethod == 'RAZORPAY'
                          ? 'Pay ${CurrencyFormatter.format(cart.total)} via Razorpay'
                          : 'Confirm Cash on Delivery Order',
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRow(String label, String value, {bool isGreen = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTypography.bodySmall.copyWith(color: AppColors.textSecondary)),
          Text(
            value,
            style: AppTypography.bodySmall.copyWith(
              fontWeight: FontWeight.w600,
              color: isGreen ? AppColors.success : AppColors.deepCharcoal,
            ),
          ),
        ],
      ),
    );
  }
}
