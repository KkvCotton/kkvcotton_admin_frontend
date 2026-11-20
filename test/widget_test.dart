import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_button.dart';
import 'package:kkvcotton_admin_frontend/common/components/app_status_badge.dart';
import 'package:kkvcotton_admin_frontend/core/network/api_response.dart';
import 'package:kkvcotton_admin_frontend/core/utils/currency_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/utils/date_formatter.dart';
import 'package:kkvcotton_admin_frontend/core/validators/form_validators.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';
import 'package:kkvcotton_admin_frontend/customer/features/cart/presentation/providers/cart_provider.dart';

void main() {
  group('Formatting & Utility Unit Tests', () {
    test('CurrencyFormatter formats INR correctly', () {
      expect(CurrencyFormatter.format(1499.00), contains('1,499.00'));
      expect(CurrencyFormatter.format(0), contains('0.00'));
      expect(CurrencyFormatter.format(null), contains('0.00'));
    });

    test('DateFormatter handles null and dates consistently', () {
      expect(DateFormatter.formatDate(null), '—');
      expect(DateFormatter.formatDateTime(null), '—');
      final date = DateTime(2026, 11, 18, 12, 30);
      expect(DateFormatter.formatShortDate(date), contains('18/11/2026'));
    });
  });

  group('Validation Unit Tests', () {
    test('FormValidators.email validates emails correctly', () {
      expect(FormValidators.email(null), isNotNull);
      expect(FormValidators.email(''), isNotNull);
      expect(FormValidators.email('invalid-email'), isNotNull);
      expect(FormValidators.email('admin@kkvcotton.com'), isNull);
    });

    test('FormValidators.password checks min length', () {
      expect(FormValidators.password('123', minLength: 6), isNotNull);
      expect(FormValidators.password('secret123', minLength: 6), isNull);
    });

    test('FormValidators.positiveNumber checks price values', () {
      expect(FormValidators.positiveNumber('-10', 'Price'), isNotNull);
      expect(FormValidators.positiveNumber('abc', 'Price'), isNotNull);
      expect(FormValidators.positiveNumber('999.50', 'Price'), isNull);
    });
  });

  group('API Envelope Deserialization Tests', () {
    test('ApiResponse parses successful responses', () {
      final json = {
        'success': true,
        'message': 'Success',
        'data': {'id': 1, 'name': 'Cotton Dhoti'},
        'errorCode': null,
        'errors': null,
      };

      final response = ApiResponse.fromJson(json, (raw) => (raw as Map)['name'] as String);
      expect(response.success, isTrue);
      expect(response.data, 'Cotton Dhoti');
      expect(response.errorCode, isNull);
    });

    test('PagedResponse parses pagination metadata accurately', () {
      final json = {
        'content': ['Item 1', 'Item 2'],
        'page': 0,
        'size': 10,
        'totalElements': 2,
        'totalPages': 1,
        'first': true,
        'last': true,
      };

      final paged = PagedResponse<String>.fromJson(json, (item) => item.toString());
      expect(paged.content.length, 2);
      expect(paged.page, 0);
      expect(paged.totalElements, 2);
      expect(paged.hasNext, isFalse);
    });
  });

  group('Reusable UI Widget Smoke Tests', () {
    testWidgets('AppStatusBadge renders status text and styling correctly', (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: AppStatusBadge(status: 'CAPTURED'),
          ),
        ),
      );

      expect(find.text('Captured'), findsOneWidget);
    });

    testWidgets('AppButton executes callback and shows label', (WidgetTester tester) async {
      bool pressed = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AppButton(
              text: 'Save Record',
              onPressed: () => pressed = true,
            ),
          ),
        ),
      );

      expect(find.text('Save Record'), findsOneWidget);
      await tester.tap(find.text('Save Record'));
      expect(pressed, isTrue);
    });
  });

  group('Customer Domain Model & Calculation Tests', () {
    test('CustomerProduct parses JSON and computes discount correctly', () {
      final product = CustomerProduct.fromJson({
        'id': 10,
        'name': 'Pure Chettinad Handloom Saree',
        'slug': 'pure-chettinad-saree',
        'price': 1200.00,
        'compareAtPrice': 1500.00,
        'stockQuantity': 25,
      });

      expect(product.id, 10);
      expect(product.name, 'Pure Chettinad Handloom Saree');
      expect(product.hasDiscount, isTrue);
      expect(product.discountPercentage, 20); // (1500 - 1200) / 1500 = 20%
      expect(product.inStock, isTrue);
    });

    test('CartState computes subtotal, free shipping, tax and total accurately', () {
      final items = [
        const CartItem(
          productId: 1,
          name: 'Chettinad Saree',
          slug: 'chettinad-saree',
          unitPrice: 1000.00,
          imageUrl: '',
          quantity: 1,
          stockQuantity: 10,
        ),
      ];

      final state = CartState(items: items);
      expect(state.itemCount, 1);
      expect(state.subtotal, 1000.00);
      expect(state.shippingFee, 0.0); // >= 999 is free shipping
      expect(state.estimatedTax, 50.00); // 5% GST on 1000 = 50.00
      expect(state.total, 1050.00);
    });

    test('CartState charges standard delivery fee when below threshold', () {
      final items = [
        const CartItem(
          productId: 2,
          name: 'Handloom Towel',
          slug: 'handloom-towel',
          unitPrice: 400.00,
          imageUrl: '',
          quantity: 1,
          stockQuantity: 10,
        ),
      ];

      final state = CartState(items: items);
      expect(state.subtotal, 400.00);
      expect(state.shippingFee, 70.0); // < 999 charges ₹70
      expect(state.estimatedTax, 20.00); // 5% GST on 400 = 20.00
      expect(state.total, 490.00);
    });
  });
}
