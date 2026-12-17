import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/validators.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/domain/venue.dart';

Room _r(String id, List<Facility> f, {bool aktif = true, bool arsip = false}) =>
    Room(
      id: id,
      venueId: 'v',
      name: id,
      capacityMin: 1,
      capacityMax: 5,
      facilities: f,
      isActive: aktif,
      archivedAt: arsip ? DateTime(2026) : null,
    );

Venue _v(List<Room> rooms) => Venue(
  id: 'v',
  partnerId: 'p',
  name: 'V',
  area: 'a',
  address: 'x',
  openMinute: 480,
  closeMinute: 1200,
  rooms: rooms,
);

void main() {
  test(
    'fasilitas tempat = gabungan ruang aktif, hilang bila tak ada ruang',
    () {
      final v = _v([
        _r('a', [Facility.wifi, Facility.projector]),
        _r('b', [Facility.wifi]),
        _r('c', [Facility.whiteboard], aktif: false),
        _r('d', [Facility.privateRoom], arsip: true),
      ]);
      expect(v.roomFacilities, [Facility.projector, Facility.wifi]);
      expect(_v([]).roomFacilities, isEmpty);
    },
  );

  test('sandi: hanya minimal 8 karakter', () {
    expect(Validators.password('1234567'), isNotNull);
    expect(Validators.password('12345678'), isNull);
    expect(Validators.password('aaaaaaaa'), isNull);
  });
}
