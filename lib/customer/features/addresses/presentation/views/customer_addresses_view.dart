import 'package:flutter/material.dart';
import 'package:kkvcotton_admin_frontend/theme/app_colors.dart';
import 'package:kkvcotton_admin_frontend/theme/app_dimensions.dart';
import 'package:kkvcotton_admin_frontend/theme/app_typography.dart';
import 'package:kkvcotton_admin_frontend/core/utils/responsive_layout.dart';
import 'package:kkvcotton_admin_frontend/customer/core/layout/customer_scaffold.dart';

class CustomerAddressesView extends StatefulWidget {
  const CustomerAddressesView({super.key});

  @override
  State<CustomerAddressesView> createState() => _CustomerAddressesViewState();
}

class _CustomerAddressesViewState extends State<CustomerAddressesView> {
  final List<Map<String, dynamic>> _addresses = [
    {
      'id': 1,
      'name': 'Ananya Ramaswamy',
      'line1': '12 Handloom Avenue, Anna Nagar',
      'line2': 'Opposite Cotton Heritage Center',
      'city': 'Chennai',
      'state': 'Tamil Nadu',
      'pin': '600040',
      'phone': '+91 98765 43210',
      'isDefault': true,
    },
  ];

  void _showAddDialog() {
    final nameCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final line1Ctrl = TextEditingController();
    final cityCtrl = TextEditingController(text: 'Coimbatore');
    final pinCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Delivery Address'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Recipient Name')),
              const SizedBox(height: 8),
              TextField(controller: phoneCtrl, decoration: const InputDecoration(labelText: 'Phone Number')),
              const SizedBox(height: 8),
              TextField(controller: line1Ctrl, decoration: const InputDecoration(labelText: 'Street Address')),
              const SizedBox(height: 8),
              TextField(controller: cityCtrl, decoration: const InputDecoration(labelText: 'City')),
              const SizedBox(height: 8),
              TextField(controller: pinCtrl, decoration: const InputDecoration(labelText: 'PIN Code')),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () {
              if (nameCtrl.text.isNotEmpty && line1Ctrl.text.isNotEmpty) {
                setState(() {
                  _addresses.add({
                    'id': DateTime.now().millisecondsSinceEpoch,
                    'name': nameCtrl.text,
                    'line1': line1Ctrl.text,
                    'city': cityCtrl.text,
                    'state': 'Tamil Nadu',
                    'pin': pinCtrl.text,
                    'phone': phoneCtrl.text,
                    'isDefault': false,
                  });
                });
                Navigator.pop(ctx);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.earthBrown),
            child: const Text('Save Address', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = ResponsiveLayout.isMobile(context);

    return CustomerScaffold(
      body: ResponsiveContainer(
        padding: EdgeInsets.symmetric(
          horizontal: isMobile ? 16 : 24,
          vertical: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'SHIPPING LOCATIONS',
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.earthBrown,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                      ),
                    ),
                    Text(
                      'Saved Addresses',
                      style: (isMobile
                              ? AppTypography.headlineSmall
                              : AppTypography.headlineMedium)
                          .copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppColors.deepCharcoal,
                      ),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  onPressed: _showAddDialog,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Address'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.earthBrown,
                    foregroundColor: Colors.white,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            ..._addresses.map(
              (addr) => Container(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surfaceCard,
                  borderRadius: AppDimensions.borderRadiusLarge,
                  border: Border.all(
                    color: (addr['isDefault'] as bool)
                        ? AppColors.earthBrown
                        : AppColors.borderSubtle,
                    width: (addr['isDefault'] as bool) ? 1.5 : 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          addr['name'] as String,
                          style: AppTypography.titleMedium.copyWith(fontWeight: FontWeight.w800),
                        ),
                        if (addr['isDefault'] as bool) ...[
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.warmCream,
                              borderRadius: AppDimensions.borderRadiusSmall,
                            ),
                            child: Text(
                              'Default',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.earthBrown,
                                fontWeight: FontWeight.bold,
                                fontSize: 10,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${addr['line1']}, ${addr['city']}, ${addr['state']} - ${addr['pin']}',
                      style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Contact: ${addr['phone']}',
                      style: AppTypography.bodySmall.copyWith(color: AppColors.textTertiary),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
