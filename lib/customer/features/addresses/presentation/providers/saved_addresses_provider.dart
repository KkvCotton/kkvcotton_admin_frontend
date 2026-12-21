import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kkvcotton_admin_frontend/core/storage/customer_storage.dart';
import 'package:kkvcotton_admin_frontend/customer/core/network/customer_api_client.dart';

class SavedAddressItem {
  final int id;
  final String label;
  final String recipientName;
  final String phone;
  final String addressLine1;
  final String city;
  final String state;
  final String postalCode;
  final bool isDefault;

  const SavedAddressItem({
    required this.id,
    this.label = 'Home',
    required this.recipientName,
    required this.phone,
    required this.addressLine1,
    required this.city,
    required this.state,
    required this.postalCode,
    this.isDefault = false,
  });

  String get formattedAddress => [
        addressLine1.trim(),
        city.trim(),
        if (state.trim().isNotEmpty || postalCode.trim().isNotEmpty)
          '${state.trim()} ${postalCode.trim()}'.trim(),
      ].where((s) => s.isNotEmpty).join(', ');

  SavedAddressItem copyWith({
    int? id,
    String? label,
    String? recipientName,
    String? phone,
    String? addressLine1,
    String? city,
    String? state,
    String? postalCode,
    bool? isDefault,
  }) {
    return SavedAddressItem(
      id: id ?? this.id,
      label: label ?? this.label,
      recipientName: recipientName ?? this.recipientName,
      phone: phone ?? this.phone,
      addressLine1: addressLine1 ?? this.addressLine1,
      city: city ?? this.city,
      state: state ?? this.state,
      postalCode: postalCode ?? this.postalCode,
      isDefault: isDefault ?? this.isDefault,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'label': label,
        'name': recipientName,
        'phone': phone,
        'line1': addressLine1,
        'city': city,
        'state': state,
        'pin': postalCode,
        'isDefault': isDefault,
      };

  factory SavedAddressItem.fromJson(Map<String, dynamic> json) {
    return SavedAddressItem(
      id: (json['id'] as num?)?.toInt() ??
          DateTime.now().millisecondsSinceEpoch,
      label: json['label']?.toString() ?? 'Home',
      recipientName: json['name']?.toString() ??
          json['fullName']?.toString() ??
          '',
      phone: json['phone']?.toString() ??
          json['phoneNumber']?.toString() ??
          '',
      addressLine1: json['line1']?.toString() ??
          json['addressLine1']?.toString() ??
          '',
      city: json['city']?.toString() ?? '',
      state: json['state']?.toString() ?? '',
      postalCode: json['pin']?.toString() ??
          json['postalCode']?.toString() ??
          '',
      isDefault: json['isDefault'] == true,
    );
  }
}

class SavedAddressesNotifier extends StateNotifier<List<SavedAddressItem>> {
  final CustomerStorage _storage;

  SavedAddressesNotifier(this._storage) : super(const []) {
    reload();
  }

  void reload() {
    final raw = _storage.getSavedAddresses();
    state = raw.map(SavedAddressItem.fromJson).toList();
  }

  Future<void> _persist(List<SavedAddressItem> next) async {
    state = next;
    await _storage.saveAddresses(next.map((a) => a.toJson()).toList());
  }

  Future<void> addOrUpdate(SavedAddressItem item) async {
    final exists = state.any((a) => a.id == item.id);
    final makeDefault = item.isDefault || state.isEmpty;

    List<SavedAddressItem> next = state
        .map(
          (a) => makeDefault ? a.copyWith(isDefault: false) : a,
        )
        .toList();

    final normalized = item.copyWith(isDefault: makeDefault);
    if (exists) {
      next = next.map((a) => a.id == item.id ? normalized : a).toList();
    } else {
      next = [normalized, ...next];
    }

    if (!next.any((a) => a.isDefault) && next.isNotEmpty) {
      next[0] = next[0].copyWith(isDefault: true);
    }
    await _persist(next);
  }

  Future<void> setDefault(int id) async {
    final next = state.map((a) => a.copyWith(isDefault: a.id == id)).toList();
    await _persist(next);
  }

  Future<void> remove(int id) async {
    final next = state.where((a) => a.id != id).toList();
    if (next.isNotEmpty && !next.any((a) => a.isDefault)) {
      next[0] = next[0].copyWith(isDefault: true);
    }
    await _persist(next);
  }
}

final savedAddressesProvider =
    StateNotifierProvider<SavedAddressesNotifier, List<SavedAddressItem>>(
  (ref) => SavedAddressesNotifier(ref.watch(customerStorageProvider)),
);
