import 'dart:math';

const _alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Full receipt number stored on the order and printed in full.
String newReceiptId([DateTime? now]) {
  final time = (now ?? DateTime.now()).toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  final random = Random.secure();
  final suffix = List.generate(
    6,
    (_) => _alphabet[random.nextInt(_alphabet.length)],
  ).join();
  final stamp =
      '${two(time.year % 100)}${two(time.month)}${two(time.day)}-${two(time.hour)}${two(time.minute)}${two(time.second)}';
  return 'KH-$stamp-$suffix';
}
