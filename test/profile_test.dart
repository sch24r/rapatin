import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/domain/account.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/features/penyewa/penyewa_shell.dart';
import 'package:rapatin/features/penyewa/renter_data.dart';

void main() {
  group('Profile.initials', () {
    Profile p(String n) =>
        Profile(id: '1', role: UserRole.renter, name: n, email: 'a@b.id');
    test('dua kata: huruf depan tiap kata', () {
      expect(p('Alden Pratama').initials, 'AP');
      expect(p('mamed hidayat').initials, 'MH');
    });
    test('satu kata: dua huruf pertama', () {
      expect(p('Mamed').initials, 'MA');
      expect(p('A').initials, 'A');
    });
    test('kosong: tanda tanya', () {
      expect(p('').initials, '?');
      expect(p('   ').initials, '?');
    });
  });

  group('renterData', () {
    setUp(() async {
      setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
      await deps.auth.signIn(
        email: 'penyewa1@rapatin.id',
        password: 'rapatin-demo',
      );
      await renterData.refresh();
    });

    test('toggleFavorite menyimpan lalu menghapus tempat', () {
      final v = renterData.venues;
      expect(v.length, greaterThanOrEqualTo(2));
      renterData.favorites.value = const {};
      renterData.toggleFavorite(v[0].id);
      expect(renterData.favorites.value, {v[0].id});
      renterData.toggleFavorite(v[1].id);
      expect(renterData.favorites.value, {v[0].id, v[1].id});
      renterData.toggleFavorite(v[0].id);
      expect(renterData.favorites.value, {v[1].id});
      renterData.favorites.value = const {};
    });

    test('ruangPas memilih ruang aktif terkecil yang muat', () {
      final v = renterData.venues.first;
      final n = v.rooms.where((r) => r.isActive).first.capacityMin;
      final r = ruangPas(v, n);
      expect(r, isNotNull);
      expect(r!.capacityMax, greaterThanOrEqualTo(n));
      expect(ruangPas(v, 100000), isNull);
    });
  });
}
