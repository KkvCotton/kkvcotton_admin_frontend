import 'package:intl/intl.dart';

class DateFormatter {
  DateFormatter._();

  static final DateFormat _dateTimeFormat = DateFormat('dd MMM yyyy, hh:mm a');
  static final DateFormat _dateFormat = DateFormat('dd MMM yyyy');
  static final DateFormat _shortDateFormat = DateFormat('dd/MM/yyyy');
  static final DateFormat _isoFormat = DateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'");

  static String formatDateTime(DateTime? dateTime) {
    if (dateTime == null) return '—';
    return _dateTimeFormat.format(dateTime.toLocal());
  }

  static String formatDate(DateTime? dateTime) {
    if (dateTime == null) return '—';
    return _dateFormat.format(dateTime.toLocal());
  }

  static String formatShortDate(DateTime? dateTime) {
    if (dateTime == null) return '—';
    return _shortDateFormat.format(dateTime.toLocal());
  }

  static String formatIso(DateTime dateTime) {
    return _isoFormat.format(dateTime.toUtc());
  }
}
