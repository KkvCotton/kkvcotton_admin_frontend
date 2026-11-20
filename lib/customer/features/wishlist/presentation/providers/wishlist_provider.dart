import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/storage/customer_storage.dart';
import 'package:kkvcotton_admin_frontend/customer/core/network/customer_api_client.dart';

class WishlistNotifier extends StateNotifier<Set<int>> {
  final CustomerStorage _storage;

  WishlistNotifier(this._storage) : super({}) {
    _loadPersistedWishlist();
  }

  void _loadPersistedWishlist() {
    final ids = _storage.getSavedWishlistIds();
    state = ids.toSet();
  }

  Future<void> _persist() async {
    await _storage.saveWishlistIds(state.toList());
  }

  void toggleWishlist(int productId) {
    final next = Set<int>.from(state);
    if (next.contains(productId)) {
      next.remove(productId);
    } else {
      next.add(productId);
    }
    state = next;
    _persist();
  }

  void remove(int productId) {
    if (state.contains(productId)) {
      final next = Set<int>.from(state)..remove(productId);
      state = next;
      _persist();
    }
  }

  void clear() {
    state = {};
    _persist();
  }
}

final wishlistProvider =
    StateNotifierProvider<WishlistNotifier, Set<int>>((ref) {
  final storage = ref.watch(customerStorageProvider);
  return WishlistNotifier(storage);
});
