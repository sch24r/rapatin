import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/wib.dart';

void main() {
  test('UTC 02:30 = WIB 09:30 dan kembali', () {
    final wib = wibDariIso('2026-12-10T02:30:00Z');
    expect(wib, DateTime(2026, 12, 10, 9, 30));
    expect(wibKeIso(wib), '2026-12-10T02:30:00.000Z');
  });

  test('melewati tengah malam', () {
    expect(
      wibDariInstan(DateTime.utc(2026, 12, 31, 20)),
      DateTime(2027, 1, 1, 3),
    );
    expect(
      instanDariWib(DateTime(2027, 1, 1, 3)),
      DateTime.utc(2026, 12, 31, 20),
    );
  });

  test('offset +07:00 pada ISO dibaca benar', () {
    expect(
      wibDariIso('2026-12-10T09:30:00+07:00'),
      DateTime(2026, 12, 10, 9, 30),
    );
  });
}
