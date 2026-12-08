import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/app/router.dart';
import 'package:rapatin/domain/enums.dart';

void main() {
  group('appRedirect', () {
    String? r(UserRole? role, String loc) => appRedirect(role, Uri.parse(loc));

    test('anonim: rute publik lolos, lainnya ke login membawa tujuan', () {
      expect(r(null, '/'), isNull);
      expect(r(null, '/peran'), isNull);
      expect(r(null, '/register'), isNull);
      expect(r(null, '/mitra/daftar'), isNull);
      final p = Uri.parse(r(null, '/booking/abc')!);
      expect(p.path, '/login');
      expect(p.queryParameters['peran'], 'penyewa');
      expect(p.queryParameters['dari'], '/booking/abc');
      expect(
        Uri.parse(r(null, '/mitra/booking/x')!).queryParameters['peran'],
        'mitra',
      );
    });

    test('penyewa: tak boleh /mitra/*, rute sendiri lolos', () {
      expect(r(UserRole.renter, '/mitra'), '/penyewa');
      expect(r(UserRole.renter, '/mitra/pendapatan'), '/penyewa');
      expect(r(UserRole.renter, '/booking/abc'), isNull);
      expect(r(UserRole.renter, '/bantuan?peran=penyewa'), isNull);
      expect(r(UserRole.renter, '/peran'), '/penyewa');
    });

    test('mitra: hanya /mitra/* dan rute bersama', () {
      expect(r(UserRole.partner, '/penyewa'), '/mitra');
      expect(r(UserRole.partner, '/booking/abc'), '/mitra');
      expect(r(UserRole.partner, '/mitra/booking/abc'), isNull);
      expect(r(UserRole.partner, '/ulasan/v1'), isNull);
      expect(r(UserRole.partner, '/bantuan/chat'), isNull);
    });

    test(
      'login: peran cocok → tujuan aman; peran tak cocok tetap di login',
      () {
        expect(r(UserRole.renter, '/login?peran=penyewa'), '/penyewa');
        expect(
          r(UserRole.renter, '/login?peran=penyewa&dari=%2Fbooking%2Fabc'),
          '/booking/abc',
        );
        expect(
          r(UserRole.renter, '/login?peran=penyewa&dari=%2F%2Fevil.com'),
          '/penyewa',
        );
        expect(r(UserRole.partner, '/login?peran=penyewa'), isNull);
        expect(
          r(UserRole.partner, '/login?peran=mitra&dari=%2Fpenyewa'),
          '/mitra',
        );
      },
    );
  });

  group('routeLocation', () {
    test('rute ber-id dan query', () {
      expect(routeLocation(Routes.detailBooking, 'b1'), '/booking/b1');
      expect(
        routeLocation(Routes.mitraDetailBooking, 'b1'),
        '/mitra/booking/b1',
      );
      expect(routeLocation(Routes.penyewa, 1), '/penyewa?tab=1');
      expect(routeLocation(Routes.penyewa), '/penyewa');
      expect(
        routeLocation(Routes.bantuan, Peran.mitra),
        '/bantuan?peran=mitra',
      );
      expect(
        routeLocation(Routes.login, Peran.penyewa),
        '/login?peran=penyewa',
      );
      expect(routeLocation(Routes.mitraEditRuang), '/mitra/ruang');
      expect(
        routeLocation(Routes.mitraDataTempat, 'Kopi A'),
        '/mitra/data-tempat?nama=Kopi+A',
      );
    });

    test('id tak valid melempar', () {
      expect(() => routeLocation(Routes.detailBooking, 1), throwsArgumentError);
    });
  });
}
