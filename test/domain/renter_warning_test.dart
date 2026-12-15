import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';

void main() {
  RenterWarning w(String id, {String? dispute}) => RenterWarning(
    id: id,
    renterId: 'r',
    bookingId: 'b',
    disputeId: dispute,
    reason: RenterWarningReason.damagesOrdered,
    createdAt: DateTime(2026, 12, 15),
  );

  test('dua catatan dari satu sengketa dihitung satu kasus', () {
    expect([w('1', dispute: 'd'), w('2', dispute: 'd')].kasus, 1);
  });

  test('sengketa berbeda dihitung terpisah', () {
    expect([w('1', dispute: 'a'), w('2', dispute: 'b')].kasus, 2);
  });

  test('peringatan tanpa sengketa dihitung per catatan', () {
    expect([w('1'), w('2'), w('3')].kasus, 3);
  });

  test('kosong = 0', () {
    expect(<RenterWarning>[].kasus, 0);
  });
}
