import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/admin_theme.dart';
import 'package:rapatin/admin/pages/pengguna_page.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/rincian_penalti.dart';
import 'package:rapatin/data/dummy/ids.dart';
import 'package:rapatin/data/dummy/seed_data.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/features/mitra/mitra_penalti_screen.dart';

void main() {
  late String mitra;
  late String bid;

  PartnerPenalty tambah(int n, PenaltyReason r, {DateTime? at}) {
    final db = deps.backend!;
    final id = Ids.of('penalty', 700 + n);
    return db.penalties[id] = PartnerPenalty(
      id: id,
      partnerId: mitra,
      bookingId: bid,
      reason: r,
      createdAt: at ?? DateTime.now().subtract(Duration(days: n)),
    );
  }

  void isi({int jumlah = 3}) {
    deps.backend!.penalties.removeWhere((_, p) => p.partnerId == mitra);
    for (var i = 0; i < jumlah; i++) {
      tambah(
        i,
        i == 0 ? PenaltyReason.disputeUpheld : PenaltyReason.partnerCancel,
      );
    }
  }

  setUp(() {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    final db = deps.backend!;
    bid = Ids.of('booking', 7);
    mitra = db.venues[db.booking(bid).venueId]!.partnerId;
  });

  Future<AdminStore> adminStore(WidgetTester t) async {
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
    final store = AdminStore(deps.admin, segarkanTiap: null);
    await t.runAsync(store.muat);
    addTearDown(store.dispose);
    t.view.physicalSize = const Size(1500, 1200);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    return store;
  }

  Future<void> pumpAdmin(WidgetTester t, AdminStore store) => t.pumpWidget(
    ChangeNotifierProvider.value(
      value: store,
      child: MaterialApp(
        theme: AdminTheme.light(),
        home: const Scaffold(body: PenggunaPage()),
      ),
    ),
  );

  group('admin', () {
    testWidgets(
      'mitra 3 penalti: filter, pill, tombol, dialog berisi konteks',
      (t) async {
        final db = deps.backend!;
        isi();
        final did = Ids.of('dispute', 95);
        db.disputes[did] = Dispute(
          id: did,
          bookingId: bid,
          reporterId: db.booking(bid).renterId,
          reporterRole: UserRole.renter,
          description: 'Ruangan kotor dan AC mati',
          status: DisputeStatus.resolved,
          outcome: DisputeOutcome.fullRefund,
          partnerResponse: 'AC sudah diperbaiki',
          adminNote: 'Bukti foto jelas',
          openedAt: DateTime.now().subtract(const Duration(days: 1)),
        );
        final cid = Ids.of('cancellation', 95);
        db.cancellations[cid] = Cancellation(
          id: cid,
          bookingId: bid,
          cancelledBy: CancelledBy.partner,
          reason: 'Ruangan dipakai internal',
          refundAmount: 120000,
          requestedAt: DateTime.now(),
        );
        final store = await adminStore(t);
        expect(store.mitraBermasalah(mitra), isTrue);
        await pumpAdmin(t, store);

        await t.tap(find.text('Mitra bermasalah'));
        await t.pump(const Duration(milliseconds: 300));
        expect(find.text(db.profiles[mitra]!.name), findsOneWidget);
        expect(find.text('Bermasalah'), findsOneWidget);

        await t.tap(find.text('Penalti (3)'));
        await t.pumpAndSettle();
        expect(
          find.textContaining('3 penalti: ditandai bermasalah'),
          findsOneWidget,
        );
        expect(
          find.text('Laporan penyewa dinyatakan benar admin'),
          findsOneWidget,
        );
        expect(find.text('Ruangan kotor dan AC mati'), findsOneWidget);
        expect(find.text('AC sudah diperbaiki'), findsOneWidget);
        expect(find.text('Bukti foto jelas'), findsOneWidget);
        expect(find.text('Ruangan dipakai internal'), findsNWidgets(2));
        expect(find.text('Rp120.000'), findsNWidgets(2));
      },
    );

    testWidgets('mitra 2 penalti: belum bermasalah, tapi dialog tersedia', (
      t,
    ) async {
      isi(jumlah: 2);
      final store = await adminStore(t);
      expect(store.mitraBermasalah(mitra), isFalse);
      await pumpAdmin(t, store);
      await t.enterText(
        find.byType(TextField),
        deps.backend!.profiles[mitra]!.name,
      );
      await t.pump();
      expect(find.text('Bermasalah'), findsNothing);
      await t.tap(find.text('Penalti (2)'));
      await t.pumpAndSettle();
      expect(find.text('2 dari 3 penalti.'), findsOneWidget);
    });

    testWidgets('mitra tanpa penalti tidak punya tombol', (t) async {
      isi(jumlah: 0);
      final store = await adminStore(t);
      await pumpAdmin(t, store);
      await t.enterText(
        find.byType(TextField),
        deps.backend!.profiles[mitra]!.name,
      );
      await t.pump();
      expect(find.textContaining('Penalti ('), findsNothing);
    });
  });

  group('mitra', () {
    Future<void> masuk() => deps.auth.signIn(
      email: deps.backend!.profiles[mitra]!.email,
      password: 'rapatin-demo',
    );

    Future<void> tunggu(WidgetTester t) async {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump();
    }

    testWidgets('daftar, sisa sebelum ditandai, dan detail bisa diketuk', (
      t,
    ) async {
      final db = deps.backend!;
      isi(jumlah: 0);
      tambah(1, PenaltyReason.partnerCancel);
      tambah(2, PenaltyReason.disputeUpheld);
      final cid = Ids.of('cancellation', 96);
      db.cancellations[cid] = Cancellation(
        id: cid,
        bookingId: bid,
        cancelledBy: CancelledBy.partner,
        reason: 'Renovasi mendadak',
        refundAmount: 90000,
        requestedAt: DateTime.now(),
      );
      await masuk();
      await t.pumpWidget(const MaterialApp(home: MitraPenaltiScreen()));
      await tunggu(t);
      expect(find.text('2 penalti'), findsOneWidget);
      expect(find.textContaining('Sisa 1 sebelum ditandai'), findsOneWidget);
      await t.tap(find.text('Mitra membatalkan booking yang sudah lunas'));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pumpAndSettle();
      expect(find.text('Detail penalti'), findsOneWidget);
      expect(find.text('Renovasi mendadak'), findsOneWidget);
      expect(find.text('Rp90.000'), findsOneWidget);
    });

    testWidgets('kosong: tidak ada penalti', (t) async {
      isi(jumlah: 0);
      await masuk();
      await t.pumpWidget(const MaterialApp(home: MitraPenaltiScreen()));
      await tunggu(t);
      expect(find.text('Tidak ada penalti'), findsOneWidget);
    });

    testWidgets('hanya penalti milik sendiri yang tampil', (t) async {
      isi(jumlah: 1);
      final lain = SeedData.partnerIds.firstWhere((x) => x != mitra);
      final id = Ids.of('penalty', 799);
      deps.backend!.penalties[id] = PartnerPenalty(
        id: id,
        partnerId: lain,
        bookingId: bid,
        reason: PenaltyReason.partnerCancel,
        createdAt: DateTime.now(),
      );
      await masuk();
      await t.pumpWidget(const MaterialApp(home: MitraPenaltiScreen()));
      await tunggu(t);
      expect(find.text('1 penalti'), findsOneWidget);
    });

    testWidgets('penalti baru muncul otomatis', (t) async {
      isi(jumlah: 0);
      await masuk();
      await t.pumpWidget(const MaterialApp(home: MitraPenaltiScreen()));
      await tunggu(t);
      expect(find.text('Tidak ada penalti'), findsOneWidget);
      tambah(1, PenaltyReason.partnerCancel);
      deps.backend!.notify();
      await tunggu(t);
      expect(find.text('1 penalti'), findsOneWidget);
    });
  });

  group('rincianPenalti', () {
    test('booking tidak ditemukan tetap menampilkan kejadian', () {
      final p = PartnerPenalty(
        id: 'p',
        partnerId: 'm',
        bookingId: 'x',
        reason: PenaltyReason.partnerCancel,
        createdAt: DateTime(2026, 12, 15),
      );
      final rows = rincianPenalti(p, null, admin: true);
      expect(rows.first, ('Kejadian', PenaltyReason.partnerCancel.label));
      expect(rows.last, ('Booking', 'Tidak ditemukan'));
    });
  });
}
