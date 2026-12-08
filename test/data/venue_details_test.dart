import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/errors.dart';
import 'package:rapatin/domain/bank_account.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/domain/venue.dart';

/// Detail tempat, kontak, dan edit promo/menu oleh mitra.
void main() {
  late AppDependencies d;
  setUp(() async {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    d = deps;
    await d.auth.signIn(email: 'mitra1@rapatin.id', password: 'rapatin-demo');
  });

  test('detail tempat dan kontak tersimpan', () async {
    final v = (await d.venues.mine(d.auth.currentUser!.id))!;
    await d.venues.saveVenue(
      v.copyWith(
        description: 'Tempat nyaman',
        houseRules: 'Dilarang merokok',
        facilities: const [Facility.wifi],
        closedWeekdays: const [7],
        priceIncludesTax: true,
      ),
      contact: VenueContact(
        venueId: v.id,
        phone: '081234567890',
        whatsapp: '081234567890',
      ),
    );
    final lagi = (await d.venues.mine(v.partnerId))!;
    expect(lagi.description, 'Tempat nyaman');
    expect(lagi.facilities, [Facility.wifi]);
    expect(lagi.closedWeekdays, [7]);
    expect(lagi.priceIncludesTax, isTrue);
    expect(lagi.rooms.length, v.rooms.length, reason: 'ruang tak berubah');
    expect((await d.venues.myContact())!.whatsapp, '081234567890');
  });

  test('edit promo dan menu menjaga id', () async {
    final v = (await d.venues.mine(d.auth.currentUser!.id))!;
    final p = await d.venues.savePromo(
      Promo(
        id: '',
        venueId: v.id,
        name: 'jam sepi',
        startMinute: 14 * 60,
        endMinute: 16 * 60,
        weekdays: const [1, 2],
        percent: 10,
      ),
    );
    final u = await d.venues.savePromo(
      p.copyWith(name: 'Siang hemat', percent: 20, minGuests: 5),
    );
    expect(u.id, p.id);
    final lagi = (await d.venues.mine(v.partnerId))!;
    final cari = lagi.promos.where((x) => x.id == p.id).toList();
    expect(cari, hasLength(1));
    expect(cari.single.name, 'Siang hemat');
    expect(cari.single.minGuests, 5);

    final m = v.menu.first;
    await d.venues.saveMenuItem(m.copyWith(name: 'Ganti nama', photo: null));
    final menu = (await d.venues.mine(v.partnerId))!.menu
        .firstWhere((x) => x.id == m.id);
    expect(menu.name, 'Ganti nama');
    expect(menu.photo, isNull);
  });

  test('favorit tersimpan per akun', () async {
    await d.auth.signOut();
    await d.auth.signIn(email: 'penyewa1@rapatin.id', password: 'rapatin-demo');
    final venue = (await d.venues.listVerified()).first;
    await d.favorites.add(venue.id);
    expect(await d.favorites.ids(), {venue.id});
    await d.auth.signOut();
    await d.auth.signIn(email: 'penyewa2@rapatin.id', password: 'rapatin-demo');
    expect(await d.favorites.ids(), isEmpty);
    await d.auth.signOut();
    await d.auth.signIn(email: 'penyewa1@rapatin.id', password: 'rapatin-demo');
    await d.favorites.remove(venue.id);
    expect(await d.favorites.ids(), isEmpty);
  });

  test(
    'ubah data tempat terverifikasi tidak memicu verifikasi ulang',
    () async {
      final v = (await d.venues.mine(d.auth.currentUser!.id))!;
      expect(v.verification, VerificationStatus.verified);
      final a = await d.venues.saveVenue(v.copyWith(description: 'baru'));
      expect(a.verification, VerificationStatus.verified);
      final b = await d.venues.saveVenue(v.copyWith(address: 'Jl. Baru 1'));
      expect(b.verification, VerificationStatus.verified);
      expect(b.verifiedAt, v.verifiedAt);
      expect(
        (await d.venues.listVerified()).where((x) => x.id == v.id),
        isNotEmpty,
      );
    },
  );

  test('rekening pencairan tak berubah lewat updateProfile', () async {
    final u = d.auth.currentUser!;
    final asli = u.payoutAccount;
    await d.auth.updateProfile(
      u.copyWith(
        payoutAccount: const BankAccount(
          bank: 'X',
          accountNumber: '1',
          accountName: 'Y',
        ),
      ),
    );
    expect(d.auth.currentUser!.payoutAccount, asli);
  });

  test(
    'edit organisasi menyimpan anggota & anggaran, milik orang lain ditolak',
    () async {
      await d.auth.signOut();
      await d.auth.signIn(
        email: 'penyewa1@rapatin.id',
        password: 'rapatin-demo',
      );
      final o = (await d.organizations.mine()).first;
      final u = await d.organizations.save(
        o.copyWith(name: 'Nama Baru', groupSize: 40, budgetPerPerson: 25000),
      );
      expect(u.id, o.id);
      final lagi = (await d.organizations.mine()).firstWhere(
        (x) => x.id == o.id,
      );
      expect(lagi.name, 'Nama Baru');
      expect(lagi.groupSize, 40);
      expect(lagi.budgetPerPerson, 25000);
      await d.auth.signOut();
      await d.auth.signIn(
        email: 'penyewa2@rapatin.id',
        password: 'rapatin-demo',
      );
      expect(
        () => d.organizations.save(o.copyWith(name: 'Curi')),
        throwsA(isA<RuleViolation>()),
      );
    },
  );
}
