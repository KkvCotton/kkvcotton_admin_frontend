import 'package:flutter/services.dart';

Future<String> exportCsvReport(String fileName, String csvContent) async {
  await Clipboard.setData(ClipboardData(text: csvContent));
  return 'Report CSV copied to clipboard ($fileName).';
}
