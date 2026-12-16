String formatPence(int pence) {
  final pounds = pence / 100;
  return '£${pounds.toStringAsFixed(2)}';
}

String poundsInput(int pence) => (pence / 100).toStringAsFixed(2);

/// Reads "5.50", "£5.50" or "5" as pence. Returns null when it is not a price.
int? parsePounds(String value) {
  final cleaned = value.replaceAll(RegExp(r'[£,\s]'), '');
  if (!RegExp(r'^\d+(\.\d{0,2})?$').hasMatch(cleaned)) return null;
  return (double.parse(cleaned) * 100).round();
}
