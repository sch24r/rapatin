import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/admin_theme.dart';
import 'package:rapatin/admin/pages/beranda_page.dart';
import 'package:rapatin/admin/pages/sengketa_page.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/data/dummy/ids.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';

/// Sengketa yang sudah diputuskan (ganti rugi) tetap muncul di antrian admin
/// selama ada bukti bayar yang belum diverifikasi atau ganti rugi menunggak.
void main() {
  late String bid;
  late String did;

  setUp(() {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    bid = Ids.of('booking', 7);
    did = Ids.of('dispute', 97);
  });

  void sengketaGantiRugi({DateTime? overdue, int dibayar = 0}) {
    final db = deps.backend!;
    db.disputes[did] = Dispute(
      id: did,
      bookingId: bid,
      reporterId: db.venues[db.booking(bid).venueId]!.partnerId,
      reporterRole: UserRole.partner,
      description: 'Kursi patah',
      status: DisputeStatus.resolved,
      outcome: DisputeOutcome.damages,
      damagesAmount: 200000,
      damagesPaid: dibayar,
      damagesDueAt: DateTime.now().add(const Duration(days: 1)),
      damagesOverdueAt: overdue,
      openedAt: DateTime.now().subtract(const Duration(days: 4)),
      resolvedAt: DateTime.now().subtract(const Duration(days: 3)),
    );
  }

  void buktiMenunggu() {
    final id = Ids.of('payment', 97);
    deps.backend!.payments[id] = Payment(
      id: id,
      bookingId: bid,
      disputeId: did,
      proofPath: 'payment-proofs/x/ganti.jpg',
      proofHash: 'h97',
      senderBank: 'BCA',
      senderAccountName: 'Penyewa',
      uploadedAt: DateTime.now().subtract(const Duration(hours: 2)),
    );
  }

  Future<AdminStore> adminStore(WidgetTester t) async {
    await deps.auth.signIn(email: 'admin@rapatin.id', password: 'rapatin-demo');
    final store = AdminStore(deps.admin, segarkanTiap: null);
    await t.runAsync(store.muat);
    addTearDown(store.dispose);
    t.view.physicalSize = const Size(1600, 1400);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    return store;
  }

  Widget app(AdminStore s, Widget halaman) => ChangeNotifierProvider.value(
    value: s,
    child: MaterialApp(
      theme: AdminTheme.light(),
      home: Scaffold(body: halaman),
    ),
  );

  testWidgets(
    'bukti ganti rugi menunggu masuk antrian walau sengketa selesai',
    (t) async {
      sengketaGantiRugi();
      buktiMenunggu();
      final s = await adminStore(t);
      expect(s.sengketaTerbuka.any((x) => x.dispute.id == did), isFalse);
      expect(s.gantiRugiMenunggu.map((x) => x.dispute.id), contains(did));
      expect(s.sengketaPerluTindakan.map((x) => x.dispute.id), contains(did));
      // Tidak dihitung dua kali.
      expect(
        s.sengketaPerluTindakan.where((x) => x.dispute.id == did),
        hasLength(1),
      );

      await t.pumpWidget(app(s, const SengketaPage()));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Perlu tindakan ·'), findsOneWidget);
      expect(find.text('Bukti menunggu'), findsOneWidget);
    },
  );

  testWidgets('beranda: tile bukti ganti rugi & tugas ikut bertambah', (
    t,
  ) async {
    final s0 = await adminStore(t);
    final dasar = s0.sengketaPerluTindakan.length;
    sengketaGantiRugi();
    buktiMenunggu();
    final s = await adminStore(t);
    expect(s.sengketaPerluTindakan.length, dasar + 1);
    await t.pumpWidget(app(s, const BerandaPage()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('Bukti ganti rugi'), findsWidgets);
    expect(find.textContaining('Ganti rugi'), findsWidgets);
    expect(find.textContaining('tugas menunggu'), findsOneWidget);
  });

  testWidgets('ganti rugi menunggak muncul di antrian dan diberi tanda', (
    t,
  ) async {
    sengketaGantiRugi(overdue: DateTime.now());
    final s = await adminStore(t);
    expect(s.gantiRugiMenunggak.map((x) => x.dispute.id), contains(did));
    expect(s.gantiRugiMenunggu.map((x) => x.dispute.id), isNot(contains(did)));
    expect(s.sengketaPerluTindakan.map((x) => x.dispute.id), contains(did));
    await t.pumpWidget(app(s, const SengketaPage()));
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Menunggak'), findsOneWidget);
  });

  testWidgets('ganti rugi lunas & tanpa bukti menunggu keluar dari antrian', (
    t,
  ) async {
    sengketaGantiRugi(dibayar: 200000);
    final s = await adminStore(t);
    expect(
      s.sengketaPerluTindakan.map((x) => x.dispute.id),
      isNot(contains(did)),
    );
  });
}
