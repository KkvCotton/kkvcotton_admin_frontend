import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/storage/customer_storage.dart';
import 'package:kkvcotton_admin_frontend/customer/core/network/customer_api_client.dart';
import 'package:kkvcotton_admin_frontend/customer/shared/models/customer_models.dart';

class CartState {
  final List<CartItem> items;
  final String? couponCode;
  final double discountAmount;
  final bool isLoading;

  const CartState({
    this.items = const [],
    this.couponCode,
    this.discountAmount = 0.0,
    this.isLoading = false,
  });

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  double get subtotal =>
      items.fold(0.0, (sum, item) => sum + item.totalPrice);

  // Free shipping on orders over ₹999
  double get shippingFee {
    if (subtotal == 0) return 0.0;
    return subtotal >= 999.0 ? 0.0 : 70.0;
  }

  // 5% standard GST on pure cotton textiles
  double get estimatedTax {
    final taxable = (subtotal - discountAmount).clamp(0.0, double.infinity);
    return double.parse((taxable * 0.05).toStringAsFixed(2));
  }

  double get total {
    if (subtotal == 0) return 0.0;
    final discounted = (subtotal - discountAmount).clamp(0.0, double.infinity);
    return double.parse((discounted + shippingFee + estimatedTax).toStringAsFixed(2));
  }

  bool get isEmpty => items.isEmpty;

  CartState copyWith({
    List<CartItem>? items,
    String? couponCode,
    double? discountAmount,
    bool? isLoading,
    bool clearCoupon = false,
  }) {
    return CartState(
      items: items ?? this.items,
      couponCode: clearCoupon ? null : (couponCode ?? this.couponCode),
      discountAmount: clearCoupon ? 0.0 : (discountAmount ?? this.discountAmount),
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class CartNotifier extends StateNotifier<CartState> {
  final CustomerStorage _storage;

  CartNotifier(this._storage) : super(const CartState()) {
    _loadPersistedCart();
  }

  void _loadPersistedCart() {
    final raw = _storage.getSavedCartItems();
    if (raw.isNotEmpty) {
      final items = raw.map((json) => CartItem.fromJson(json)).toList();
      state = state.copyWith(items: items);
    }
  }

  Future<void> _persist() async {
    final jsonList = state.items.map((i) => i.toJson()).toList();
    await _storage.saveCartItems(jsonList);
  }

  void addItem(CartItem item) {
    final existingIndex =
        state.items.indexWhere((i) => i.productId == item.productId);

    List<CartItem> updated;
    if (existingIndex >= 0) {
      final existing = state.items[existingIndex];
      final newQty = (existing.quantity + item.quantity).clamp(1, existing.stockQuantity);
      updated = List.of(state.items);
      updated[existingIndex] = existing.copyWith(quantity: newQty);
    } else {
      updated = [...state.items, item];
    }

    state = state.copyWith(items: updated);
    _persist();
  }

  void updateQuantity(int productId, int quantity) {
    if (quantity <= 0) {
      removeItem(productId);
      return;
    }

    final updated = state.items.map((item) {
      if (item.productId == productId) {
        final clampedQty = quantity.clamp(1, item.stockQuantity);
        return item.copyWith(quantity: clampedQty);
      }
      return item;
    }).toList();

    state = state.copyWith(items: updated);
    _persist();
  }

  void removeItem(int productId) {
    final updated = state.items.where((i) => i.productId != productId).toList();
    state = state.copyWith(items: updated);
    _persist();
  }

  void clearCart() {
    state = const CartState();
    _persist();
  }

  bool applyCoupon(String code) {
    final trimmed = code.trim().toUpperCase();
    if (trimmed == 'COTTON10' && state.subtotal > 0) {
      final discount = double.parse((state.subtotal * 0.10).toStringAsFixed(2));
      state = state.copyWith(couponCode: trimmed, discountAmount: discount);
      return true;
    } else if (trimmed == 'KKVWELCOME' && state.subtotal >= 1000) {
      state = state.copyWith(couponCode: trimmed, discountAmount: 150.0);
      return true;
    }
    return false;
  }

  void removeCoupon() {
    state = state.copyWith(clearCoupon: true);
  }
}

final cartProvider = StateNotifierProvider<CartNotifier, CartState>((ref) {
  final storage = ref.watch(customerStorageProvider);
  return CartNotifier(storage);
});
