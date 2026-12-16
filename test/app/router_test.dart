import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/app/router.dart';
import 'package:rapatin/data/repositories/repositories.dart';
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
        // Sudah masuk sebagai peran lain: tak boleh tinggal di layar masuk.
        expect(r(UserRole.partner, '/login?peran=penyewa'), '/mitra');
        expect(r(UserRole.renter, '/login?peran=mitra'), '/penyewa');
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

  group('appRedirect dengan hasil tautan email', () {
    String? r(UserRole? role, String loc, AuthLink? link) =>
        appRedirect(role, Uri.parse(loc), link: link);
    const reset = AuthLink(AuthLinkEvent.passwordRecovery);

    test('reset sandi: semua rute dibelokkan ke atur-sandi', () {
      expect(r(UserRole.renter, '/penyewa', reset), Routes.aturSandi);
      expect(r(null, '/login', reset), Routes.aturSandi);
      expect(r(UserRole.renter, Routes.aturSandi, reset), isNull);
    });

    test('email terkonfirmasi: layar sambutan, hanya bila sudah masuk', () {
      const c = AuthLink(AuthLinkEvent.emailConfirmed);
      expect(r(UserRole.renter, '/penyewa', c), Routes.emailTerkonfirmasi);
      expect(r(UserRole.renter, Routes.emailTerkonfirmasi, c), isNull);
      expect(r(null, '/login', c), isNull);
    });

    test('tautan rusak: layar penjelasan membawa alasan, tanpa login', () {
      const bad = AuthLink(AuthLinkEvent.linkInvalid, reason: 'link_expired');
      final u = Uri.parse(r(null, '/', bad)!);
      expect(u.path, Routes.tautanTidakBerlaku);
      expect(u.queryParameters['alasan'], 'link_expired');
      expect(r(null, Routes.tautanTidakBerlaku, bad), isNull);
    });

    test('tanpa tautan: layar tautan tak bisa dibuka manual', () {
      expect(r(null, Routes.aturSandi, null), Routes.login);
      expect(r(UserRole.renter, Routes.emailTerkonfirmasi, null), '/penyewa');
      expect(r(null, Routes.tautanTidakBerlaku, null), isNull);
    });
  });
}
