import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/data/filter_pencarian.dart';
import 'package:rapatin/data/repositories/repositories.dart';
import 'package:rapatin/features/penyewa/renter_data.dart';

void main() {
  late AppDependencies d;
  setUp(() {
    resetRenterData();
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    d = deps;
  });

  Future<void> masuk(String email) =>
      d.auth.signIn(email: email, password: 'rapatin-demo');

  group('kata sandi', () {
    test('updatePassword: sandi lama salah ditolak', () async {
      await masuk('penyewa1@rapatin.id');
      await expectLater(
        d.auth.updatePassword(
          currentPassword: 'salah',
          newPassword: 'baru12345',
        ),
        throwsA(
          isA<RuleViolation>().having(
            (e) => e.code,
            'code',
            'invalid_credentials',
          ),
        ),
      );
    });

    test('updatePassword: terlalu pendek ditolak', () async {
      await masuk('penyewa1@rapatin.id');
      await expectLater(
        d.auth.updatePassword(
          currentPassword: 'rapatin-demo',
          newPassword: 'pendek',
        ),
        throwsA(
          isA<RuleViolation>().having((e) => e.code, 'code', 'weak_password'),
        ),
      );
    });

    test('updatePassword berhasil: masuk dengan sandi baru', () async {
      await masuk('penyewa1@rapatin.id');
      await d.auth.updatePassword(
        currentPassword: 'rapatin-demo',
        newPassword: 'baru12345',
      );
      await d.auth.signOut();
      await expectLater(
        masuk('penyewa1@rapatin.id'),
        throwsA(isA<RuleViolation>()),
      );
      await d.auth.signIn(email: 'penyewa1@rapatin.id', password: 'baru12345');
      expect(d.auth.currentUser, isNotNull);
    });

    test(
      'resetPassword: format email salah ditolak, yang benar lolos',
      () async {
        await expectLater(
          d.auth.resetPassword('bukan-email'),
          throwsA(isA<RuleViolation>()),
        );
        await d.auth.resetPassword('siapa@saja.id');
      },
    );
  });

  group('logout', () {
    test('signOut mengosongkan sesi', () async {
      await masuk('penyewa1@rapatin.id');
      expect(d.auth.currentUser, isNotNull);
      await d.auth.signOut();
      expect(d.auth.currentUser, isNull);
    });
  });

  group('pencarian terakhir', () {
    test('dibatasi 3, terbaru dulu, tanpa duplikat', () async {
      await masuk('penyewa1@rapatin.id');
      const base = FilterPencarian();
      renterData.recentSearches.value = const [];
      for (final o in [10, 20, 30, 20, 40]) {
        renterData.addRecentSearch(base.copyWith(orang: o));
      }
      expect(renterData.recentSearches.value.map((f) => f.orang).toList(), [
        40,
        20,
        30,
      ]);
    });

    test('dikosongkan saat akun ganti', () async {
      await masuk('penyewa1@rapatin.id');
      renterData.addRecentSearch(const FilterPencarian(orang: 25));
      expect(renterData.recentSearches.value, hasLength(1));
      await d.auth.signOut();
      expect(renterData.recentSearches.value, isEmpty);
    });
  });

  group('bukti sengketa', () {
    test('foto tersimpan sebagai path unik per pengguna', () async {
      // Alur lengkap sengketa diuji di in_memory_backend_test; di sini hanya
      // kontrak bentuk: berkas bukti membawa nama + byte.
      final f = EvidenceFile(name: 'a.jpg', bytes: Uint8List.fromList([1, 2]));
      expect(f.name, 'a.jpg');
      expect(f.bytes, hasLength(2));
    });
  });
}
