import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/features/shared/ulasan.dart';

import '../helpers/screen_harness.dart';

/// Bukti layar ulasan benar-benar tampil (bukan hanya kode yang terpasang).
void main() {
  setUp(setupDummy);

  Future<String> venueDenganUlasan(String email) async {
    await masuk(email);
    final semua = await deps.venues.listVerified();
    for (final v in semua) {
      final r = await deps.venues.reviews(v.id);
      if (r.any((x) => (x.comment ?? '').contains('Tempatnya nyaman'))) {
        return v.id;
      }
    }
    throw StateError('tidak ada tempat berulasan');
  }

  testWidgets('penyewa melihat ulasan: nama tampil / disamarkan + balasan', (
    t,
  ) async {
    late String id;
    await t.runAsync(() async => id = await venueDenganUlasan(kEmailPenyewa));
    await t.pumpWidget(MaterialApp(home: UlasanTempatScreen(venueId: id)));
    await tungguNyata(t);
    await t.pump();
    expect(find.text('Ulasan'), findsOneWidget);
    expect(find.textContaining('Tempatnya nyaman'), findsOneWidget);
    expect(find.textContaining('Terima kasih, ditunggu'), findsOneWidget);
    expect(
      find.text('Balas'),
      findsNothing,
      reason: 'penyewa tak bisa membalas',
    );
  });

  testWidgets('mitra melihat tombol Balas dan Laporkan', (t) async {
    late String id;
    await t.runAsync(() async {
      id = await venueDenganUlasan(kEmailPenyewa);
      await deps.auth.signOut();
      final pemilik = (await deps.venues.byId(id)).partnerId;
      final email = {
        'mitra1@rapatin.id',
        'mitra2@rapatin.id',
        'mitra3@rapatin.id',
      };
      for (final e in email) {
        await masuk(e);
        if (deps.auth.currentUser!.id == pemilik) break;
        await deps.auth.signOut();
      }
    });
    await t.pumpWidget(
      MaterialApp(home: UlasanTempatScreen(venueId: id, bisaBalas: true)),
    );
    await tungguNyata(t);
    await t.pump();
    expect(find.text('Laporkan'), findsWidgets);
    expect(find.textContaining('balasan', findRichText: true), findsWidgets);
  });

  testWidgets('halaman tempat memuat bagian "Ulasan panitia" dengan isi', (
    t,
  ) async {
    late String id;
    await t.runAsync(() async => id = await venueDenganUlasan(kEmailPenyewa));
    final v = await t.runAsync(() => deps.venues.byId(id));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(child: UlasanSection(venue: v!)),
        ),
      ),
    );
    await tungguNyata(t);
    await t.pump();
    expect(find.text('Ulasan panitia'), findsOneWidget);
    expect(find.text('Lihat semua'), findsOneWidget);
    expect(find.textContaining('Tempatnya nyaman'), findsOneWidget);
  });
}
