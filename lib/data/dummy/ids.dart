/// ID deterministik berbentuk UUID, supaya seed Dart dan `seed.sql` sama.
abstract final class Ids {
  static const _kinds = {
    'profile': 1,
    'organization': 2,
    'venue': 3,
    'room': 4,
    'menu': 5,
    'promo': 6,
    'booking': 7,
    'payment': 8,
    'cancellation': 9,
    'payout': 10,
    'dispute': 11,
    'reschedule': 12,
    'notification': 13,
    'penalty': 14,
    'log': 15,
    'block': 16,
    'thread': 17,
    'message': 18,
    'rating': 19,
    'warning': 20,
    'qris': 21,
    'correction': 22,
    'voucher': 23,
  };

  static String of(String kind, int n) {
    final k = _kinds[kind] ?? (throw ArgumentError('kind $kind'));
    final a = k.toRadixString(16).padLeft(8, '0');
    final b = n.toRadixString(16).padLeft(12, '0');
    return '$a-0000-4000-8000-$b';
  }
}
