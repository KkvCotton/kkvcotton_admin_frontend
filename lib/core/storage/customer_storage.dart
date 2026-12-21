import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Isolated storage service for customer authentication, local cart,
/// and customer preferences. Completely decoupled from admin credentials.
class CustomerStorage {
  final SharedPreferences _prefs;

  CustomerStorage(this._prefs);

  static const String _customerTokenKey = 'kkv_customer_token';
  static const String _customerRefreshTokenKey = 'kkv_customer_refresh_token';
  static const String _customerProfileKey = 'kkv_customer_profile';
  static const String _guestCartKey = 'kkv_customer_cart_items';
  static const String _wishlistKey = 'kkv_customer_wishlist_ids';
  static const String _savedAddressesKey = 'kkv_customer_saved_addresses';
  static const String _recentSearchesKey = 'kkv_customer_recent_searches';
  static const String _readNotificationsKey = 'kkv_customer_read_notifications';
  static const String _accountSettingsKey = 'kkv_customer_account_settings';

  // Customer Auth
  String? getCustomerToken() => _prefs.getString(_customerTokenKey);

  Future<bool> saveCustomerToken(String token) =>
      _prefs.setString(_customerTokenKey, token);

  String? getRefreshToken() => _prefs.getString(_customerRefreshTokenKey);

  Future<bool> saveRefreshToken(String token) =>
      _prefs.setString(_customerRefreshTokenKey, token);

  Map<String, dynamic>? getCustomerProfile() {
    final raw = _prefs.getString(_customerProfileKey);
    if (raw == null) return null;
    try {
      return jsonDecode(raw) as Map<String, dynamic>;
    } catch (_) {
      return null;
    }
  }

  Future<bool> saveCustomerProfile(Map<String, dynamic> profile) =>
      _prefs.setString(_customerProfileKey, jsonEncode(profile));

  bool isAuthenticated() {
    final token = getCustomerToken();
    return token != null && token.isNotEmpty;
  }

  Future<void> clearCustomerSession() async {
    await _prefs.remove(_customerTokenKey);
    await _prefs.remove(_customerRefreshTokenKey);
    await _prefs.remove(_customerProfileKey);
  }

  // Guest & Persistent Cart
  List<Map<String, dynamic>> getSavedCartItems() {
    final raw = _prefs.getString(_guestCartKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<bool> saveCartItems(List<Map<String, dynamic>> items) =>
      _prefs.setString(_guestCartKey, jsonEncode(items));

  // Wishlist Product IDs
  List<int> getSavedWishlistIds() {
    final raw = _prefs.getStringList(_wishlistKey);
    if (raw == null) return [];
    return raw.map((e) => int.tryParse(e) ?? 0).where((id) => id > 0).toList();
  }

  Future<bool> saveWishlistIds(List<int> ids) =>
      _prefs.setStringList(_wishlistKey, ids.map((e) => e.toString()).toList());

  // Saved Addresses
  List<Map<String, dynamic>> getSavedAddresses() {
    final raw = _prefs.getString(_savedAddressesKey);
    if (raw == null) return [];
    try {
      final list = jsonDecode(raw) as List;
      return list.cast<Map<String, dynamic>>();
    } catch (_) {
      return [];
    }
  }

  Future<bool> saveAddresses(List<Map<String, dynamic>> addresses) =>
      _prefs.setString(_savedAddressesKey, jsonEncode(addresses));

  // Recent Searches
  List<String> getRecentSearches() =>
      _prefs.getStringList(_recentSearchesKey) ?? const <String>[];

  Future<bool> saveRecentSearches(List<String> searches) =>
      _prefs.setStringList(_recentSearchesKey, searches);

  Future<bool> addRecentSearch(String term, {int maxItems = 6}) {
    final trimmed = term.trim();
    if (trimmed.isEmpty) return Future.value(false);
    final updated = getRecentSearches()
        .where((item) => item.toLowerCase() != trimmed.toLowerCase())
        .toList();
    updated.insert(0, trimmed);
    if (updated.length > maxItems) {
      updated.removeRange(maxItems, updated.length);
    }
    return saveRecentSearches(updated);
  }

  Future<bool> clearRecentSearches() => _prefs.remove(_recentSearchesKey);

  // Read Notification IDs
  Set<String> getReadNotificationIds() =>
      (_prefs.getStringList(_readNotificationsKey) ?? const <String>[]).toSet();

  Future<bool> markNotificationsRead(Iterable<String> ids) {
    final merged = getReadNotificationIds()..addAll(ids);
    return _prefs.setStringList(_readNotificationsKey, merged.toList());
  }

  // Account Settings & Notification Preferences
  Map<String, dynamic> getAccountSettings() {
    final raw = _prefs.getString(_accountSettingsKey);
    if (raw == null) return const <String, dynamic>{};
    try {
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return const <String, dynamic>{};
    }
  }

  Future<bool> saveAccountSettings(Map<String, dynamic> settings) =>
      _prefs.setString(_accountSettingsKey, jsonEncode(settings));
}
