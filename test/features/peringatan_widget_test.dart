import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/admin_theme.dart';
import 'package:rapatin/admin/pages/pengguna_page.dart';
import 'package:rapatin/admin/pages/sengketa_page.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/data/dummy/ids.dart';
import 'package:rapatin/data/dummy/seed_data.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/features/mitra/mitra_laporan_saya_screen.dart';
import 'package:rapatin/features/penyewa/peringatan_screen.dart';

void main() {
  late String renterId;
  late String email;

  void beri(int n) {
    final db = deps.backend!;
    for (var i = 0; i < n; i++) {
      final id = Ids.of('warning', 200 + i);
      db.renterWarnings[id] = RenterWarning(
        id: id,
        renterId: renterId,
        bookingId: Ids.of('booking', 7),
        reason: RenterWarningReason.values[i % 3],
        createdAt: DateTime.now().subtract(Duration(days: i)),
      );
    }
  }

  setUp(() {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    renterId = SeedData.renterIds[1];
    email = deps.backend!.profiles[renterId]!.email;
    // Baseline test: tanpa peringatan bawaan seed; tiap test menambah sendiri.
    deps.backend!.renterWarnings.clear();
  });

  testWidgets('penyewa melihat riwayat peringatan & sisa sebelum ditandai', (
    t,
  ) async {
    beri(2);
    await deps.auth.signIn(email: email, password: 'rapatin-demo');
    await t.pumpWidget(const MaterialApp(home: PeringatanScreen()));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();
    expect(find.text('2 peringatan'), findsOneWidget);
    expect(find.textContaining('Sisa 1 sebelum ditandai'), findsOneWidget);
    expect(find.text('Laporan mitra terbukti'), findsOneWidget);
    expect(find.text('Diwajibkan ganti rugi'), findsOneWidget);
  });

  testWidgets('tanpa peringatan: pesan kosong', (t) async {
    await deps.auth.signIn(email: email, password: 'rapatin-demo');
    await t.pumpWidget(const MaterialApp(home: PeringatanScreen()));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();
    expect(find.text('Tidak ada peringatan'), findsOneWidget);
  });

  testWidgets('admin: filter Penyewa bermasalah hanya memuat ≥3 peringatan', (
    t,
  ) async {
    beri(3);
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
    final store = AdminStore(deps.admin, segarkanTiap: null);
    await t.runAsync(store.muat);
    addTearDown(store.dispose);
    t.view.physicalSize = const Size(1500, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ChangeNotifierProvider.value(
        value: store,
        child: MaterialApp(
          theme: AdminTheme.light(),
          home: const Scaffold(body: PenggunaPage()),
        ),
      ),
    );
    expect(store.penyewaBermasalah(renterId), isTrue);
    await t.tap(find.text('Penyewa bermasalah'));
    await t.pump(const Duration(milliseconds: 300));
    final nama = deps.backend!.profiles[renterId]!.name;
    expect(find.text(nama), findsOneWidget);
    expect(find.textContaining('3 peringatan'), findsOneWidget);
    expect(find.text('Bermasalah'), findsOneWidget);
    // Penyewa lain tidak ikut.
    expect(
      find.text(deps.backend!.profiles[SeedData.renterIds[0]]!.name),
      findsNothing,
    );
  });

  testWidgets('admin: sengketa refund menampilkan petunjuk menunggu rekening', (
    t,
  ) async {
    final db = deps.backend!;
    final bid = Ids.of('booking', 7);
    final d = Dispute(
      id: Ids.of('dispute', 91),
      bookingId: bid,
      reporterId: db.booking(bid).renterId,
      reporterRole: UserRole.renter,
      description: 'Proyektor mati total',
      status: DisputeStatus.resolved,
      outcome: DisputeOutcome.fullRefund,
      partnerRespondedAt: DateTime.now(),
      openedAt: DateTime.now().subtract(const Duration(hours: 3)),
      resolvedAt: DateTime.now(),
    );
    db.disputes[d.id] = d;
    db.cancellations[Ids.of('cancellation', 91)] = Cancellation(
      id: Ids.of('cancellation', 91),
      bookingId: bid,
      cancelledBy: CancelledBy.admin,
      refundAmount: 100000,
      requestedAt: DateTime.now(),
    );
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
    final store = AdminStore(deps.admin, segarkanTiap: null);
    await t.runAsync(store.muat);
    addTearDown(store.dispose);
    t.view.physicalSize = const Size(1500, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ChangeNotifierProvider.value(
        value: store,
        child: MaterialApp(
          theme: AdminTheme.light(),
          home: const Scaffold(body: SengketaPage()),
        ),
      ),
    );
    await t.tap(find.text('Selesai').first);
    await t.pump(const Duration(milliseconds: 300));
    expect(
      find.textContaining('menunggu penyewa mengisi rekening'),
      findsOneWidget,
    );
    expect(find.text('Buka Refund'), findsOneWidget);
  });

  testWidgets('penyewa: ketuk peringatan membuka detail booking & ganti rugi', (
    t,
  ) async {
    final db = deps.backend!;
    final bid = Ids.of('booking', 7);
    final did = Ids.of('dispute', 92);
    db.disputes[did] = Dispute(
      id: did,
      bookingId: bid,
      reporterId: SeedData.partnerIds[0],
      reporterRole: UserRole.partner,
      description: 'Kursi patah',
      status: DisputeStatus.resolved,
      outcome: DisputeOutcome.damages,
      damagesAmount: 150000,
      damagesPaid: 50000,
      damagesDueAt: DateTime.now().add(const Duration(days: 2)),
      openedAt: DateTime.now().subtract(const Duration(days: 1)),
    );
    final wid = Ids.of('warning', 300);
    db.renterWarnings[wid] = RenterWarning(
      id: wid,
      renterId: renterId,
      bookingId: bid,
      disputeId: did,
      reason: RenterWarningReason.damagesOrdered,
      createdAt: DateTime.now(),
    );
    await deps.auth.signIn(email: email, password: 'rapatin-demo');
    await t.pumpWidget(const MaterialApp(home: PeringatanScreen()));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();
    await t.tap(find.text('Diwajibkan ganti rugi'));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pumpAndSettle();
    expect(find.text('Kursi patah'), findsOneWidget);
    expect(find.text('Rp150.000'), findsOneWidget);
    expect(find.text('Rp50.000'), findsOneWidget);
    expect(find.textContaining('Batas bayar'), findsOneWidget);
  });

  testWidgets('admin: tombol Peringatan membuka riwayat penyewa', (t) async {
    beri(2);
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
    final store = AdminStore(deps.admin, segarkanTiap: null);
    await t.runAsync(store.muat);
    addTearDown(store.dispose);
    t.view.physicalSize = const Size(1500, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ChangeNotifierProvider.value(
        value: store,
        child: MaterialApp(
          theme: AdminTheme.light(),
          home: const Scaffold(body: PenggunaPage()),
        ),
      ),
    );
    await t.enterText(
      find.byType(TextField),
      deps.backend!.profiles[renterId]!.name,
    );
    await t.pump();
    await t.tap(find.text('Peringatan (2)'));
    await t.pumpAndSettle();
    expect(find.textContaining('Peringatan '), findsWidgets);
    expect(find.text('Laporan mitra terbukti'), findsOneWidget);
    expect(find.text('Diwajibkan ganti rugi'), findsOneWidget);
    expect(find.textContaining('2 dari 3 peringatan'), findsOneWidget);
  });

  testWidgets('mitra: Laporan & sengketa tampil dan detailnya bisa dibuka', (
    t,
  ) async {
    final db = deps.backend!;
    final bid = Ids.of('booking', 7);
    final did = Ids.of('dispute', 93);
    // Seed sudah punya laporan lain untuk mitra ini; uji hanya yang dibuat di sini.
    db.disputes.clear();
    db.disputes[did] = Dispute(
      id: did,
      bookingId: bid,
      reporterId: db.venues[db.booking(bid).venueId]!.partnerId,
      reporterRole: UserRole.partner,
      description: 'Proyektor dibawa pulang',
      renterResponse: 'Itu salah paham',
      renterRespondedAt: DateTime.now(),
      damagesAmount: 200000,
      damagesDueAt: DateTime.now().add(const Duration(days: 3)),
      openedAt: DateTime.now().subtract(const Duration(hours: 5)),
    );
    final mitra = db.venues[db.booking(bid).venueId]!.partnerId;
    await deps.auth.signIn(
      email: db.profiles[mitra]!.email,
      password: 'rapatin-demo',
    );
    await t.pumpWidget(const MaterialApp(home: MitraLaporanSayaScreen()));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();
    expect(find.textContaining('Laporanmu:'), findsOneWidget);
    expect(find.textContaining('Menunggu keputusan admin'), findsOneWidget);
    await t.tap(find.textContaining('Laporanmu:'));
    await t.pumpAndSettle();
    expect(find.text('Proyektor dibawa pulang'), findsOneWidget);
    expect(find.text('Itu salah paham'), findsOneWidget);
  });

  testWidgets('penyewa: peringatan baru muncul otomatis tanpa buka ulang', (
    t,
  ) async {
    await deps.auth.signIn(email: email, password: 'rapatin-demo');
    await t.pumpWidget(const MaterialApp(home: PeringatanScreen()));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();
    expect(find.text('Tidak ada peringatan'), findsOneWidget);
    beri(1);
    deps.backend!.notify();
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();
    expect(find.text('1 peringatan'), findsOneWidget);
  });

  testWidgets('admin: penyewa tanpa peringatan tidak punya tombol Peringatan', (
    t,
  ) async {
    beri(2);
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
    final store = AdminStore(deps.admin, segarkanTiap: null);
    await t.runAsync(store.muat);
    addTearDown(store.dispose);
    t.view.physicalSize = const Size(1500, 1000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      ChangeNotifierProvider.value(
        value: store,
        child: MaterialApp(
          theme: AdminTheme.light(),
          home: const Scaffold(body: PenggunaPage()),
        ),
      ),
    );
    // Hanya satu penyewa yang punya peringatan → tepat satu tombol Peringatan.
    // (Tombol penalti mitra diuji di penalti_widget_test.dart.)
    expect(find.text('Peringatan (2)'), findsOneWidget);
    expect(find.textContaining('Peringatan ('), findsOneWidget);
  });

  testWidgets('admin: 3 catatan dari 2 sengketa belum "bermasalah"', (t) async {
    final db = deps.backend!;
    for (var i = 0; i < 3; i++) {
      final id = Ids.of('warning', 500 + i);
      db.renterWarnings[id] = RenterWarning(
        id: id,
        renterId: renterId,
        bookingId: Ids.of('booking', 7),
        disputeId: Ids.of('dispute', i < 2 ? 70 : 71),
        reason: RenterWarningReason.values[i],
        createdAt: DateTime.now(),
      );
    }
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
    final store = AdminStore(deps.admin, segarkanTiap: null);
    await t.runAsync(store.muat);
    addTearDown(store.dispose);
    expect(store.renterWarnings.length, 3);
    expect(store.peringatanPenyewa(renterId), 2);
    expect(store.penyewaBermasalah(renterId), isFalse);
  });

  testWidgets('penyewa: banner menghitung per kasus dan menjelaskannya', (
    t,
  ) async {
    final db = deps.backend!;
    for (var i = 0; i < 2; i++) {
      final id = Ids.of('warning', 600 + i);
      db.renterWarnings[id] = RenterWarning(
        id: id,
        renterId: renterId,
        bookingId: Ids.of('booking', 7),
        disputeId: Ids.of('dispute', 80),
        reason: RenterWarningReason.values[i + 1],
        createdAt: DateTime.now(),
      );
    }
    await deps.auth.signIn(email: email, password: 'rapatin-demo');
    await t.pumpWidget(const MaterialApp(home: PeringatanScreen()));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await t.pump();
    expect(find.text('1 peringatan'), findsOneWidget);
    expect(find.textContaining('dihitung sekali'), findsOneWidget);
    expect(find.text('Diwajibkan ganti rugi'), findsOneWidget);
    expect(find.text('Ganti rugi tak dibayar'), findsOneWidget);
  });
}
