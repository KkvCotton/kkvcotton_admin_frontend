import 'package:intl/intl.dart';

class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _inrFormatter = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 2,
  );

  static final NumberFormat _inrCompactFormatter = NumberFormat.compactCurrency(
    locale: 'en_IN',
    symbol: '₹',
  );

  static String format(num? amount) {
    if (amount == null) return '₹0.00';
    return _inrFormatter.format(amount);
  }

  static String formatCompact(num? amount) {
    if (amount == null) return '₹0';
    return _inrCompactFormatter.format(amount);
  }
}
