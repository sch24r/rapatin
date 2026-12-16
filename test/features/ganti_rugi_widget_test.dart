import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/admin_theme.dart';
import 'package:rapatin/admin/pages/sengketa_page.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/data/dummy/ids.dart';
import 'package:rapatin/data/dummy/seed_data.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/features/mitra/mitra_booking_screens.dart'
    show GantiRugiDialog;
import 'package:rapatin/features/penyewa/partner_report_section.dart';
import 'package:rapatin/features/penyewa/payment_screens.dart';
import 'package:rapatin/core/format.dart';

/// Layar laporan mitra → ganti rugi benar-benar tampil dari data nyata backend.
void main() {
  final bookingId = Ids.of('booking', 7); // selesai, milik penyewa 1
  late DateTime now;

  Dispute laporan({
    DisputeStatus status = DisputeStatus.open,
    int? ganti,
    int dibayar = 0,
    DateTime? overdue,
    DateTime? renterResponded,
  }) => Dispute(
    id: Ids.of('dispute', 90),
    bookingId: bookingId,
    reporterId: SeedData.partnerIds[0],
    reporterRole: UserRole.partner,
    description: 'Tamu merusak kursi ruangan',
    status: status,
    outcome: status == DisputeStatus.resolved ? DisputeOutcome.damages : null,
    adminNote: status == DisputeStatus.resolved ? 'Terbukti' : null,
    damagesRequested: 300000,
    damagesAmount: ganti,
    damagesPaid: dibayar,
    damagesDueAt: ganti == null ? null : now.add(const Duration(days: 3)),
    damagesOverdueAt: overdue,
    renterRespondedAt: renterResponded,
    openedAt: now.subtract(const Duration(hours: 2)),
  );

  // Penyewa pemilik booking uji (bukan selalu penyewa1).
  String pemilik() =>
      deps.backend!.profiles[deps.backend!.booking(bookingId).renterId]!.email;

  setUp(() {
    now = DateTime.now();
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
  });

  testWidgets('penyewa: laporan mitra terbuka → bisa menanggapi', (t) async {
    await deps.auth.signIn(email: pemilik(), password: 'rapatin-demo');
    late BookingView v;
    await t.runAsync(() async => v = await deps.bookings.byId(bookingId));
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PartnerReportSection(view: v, dispute: laporan()),
          ),
        ),
      ),
    );
    expect(find.text('Mitra melaporkan masalah'), findsOneWidget);
    expect(find.textContaining('Mitra meminta ganti rugi'), findsOneWidget);
    expect(find.text('Tanggapi laporan'), findsOneWidget);
    expect(find.text('Bayar ganti rugi'), findsNothing);
  });

  testWidgets('penyewa: ganti rugi menunggak → diblokir, tombol bayar ada', (
    t,
  ) async {
    await deps.auth.signIn(email: pemilik(), password: 'rapatin-demo');
    late BookingView v;
    await t.runAsync(() async => v = await deps.bookings.byId(bookingId));
    final d = laporan(
      status: DisputeStatus.resolved,
      ganti: 200000,
      dibayar: 50000,
      overdue: now,
      renterResponded: now,
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PartnerReportSection(view: v, dispute: d),
          ),
        ),
      ),
    );
    expect(find.text('Laporan mitra diputuskan'), findsOneWidget);
    expect(find.text('Ganti rugi menunggak'), findsOneWidget);
    expect(find.textContaining('tak bisa booking baru'), findsOneWidget);
    expect(find.text('Bayar ganti rugi'), findsOneWidget);
    expect(find.text('Tanggapi laporan'), findsNothing);
  });

  testWidgets('penyewa: ganti rugi lunas → tanpa tombol bayar', (t) async {
    await deps.auth.signIn(email: pemilik(), password: 'rapatin-demo');
    late BookingView v;
    await t.runAsync(() async => v = await deps.bookings.byId(bookingId));
    final d = laporan(
      status: DisputeStatus.resolved,
      ganti: 200000,
      dibayar: 200000,
      renterResponded: now,
    );
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: PartnerReportSection(view: v, dispute: d),
          ),
        ),
      ),
    );
    expect(find.text('Ganti rugi lunas'), findsOneWidget);
    expect(find.text('Bayar ganti rugi'), findsNothing);
  });

  testWidgets('admin: panel ganti rugi tampil di sengketa selesai', (t) async {
    final db = deps.backend!;
    final d = laporan(
      status: DisputeStatus.resolved,
      ganti: 200000,
      dibayar: 50000,
      renterResponded: now,
    );
    db.disputes[d.id] = d;
    db.payments[Ids.of('payment', 90)] = Payment(
      id: Ids.of('payment', 90),
      bookingId: bookingId,
      disputeId: d.id,
      proofPath: 'payment-proofs/x/90.jpg',
      proofHash: 'h90',
      senderBank: 'BCA',
      senderAccountName: 'Alden Pratama',
      uploadedAt: now,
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
    // Sengketa selesai dengan bukti bayar menunggu verifikasi masuk tab
    // "Perlu tindakan" (bukan "Selesai").
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Bukti menunggu'), findsOneWidget);
    await t.tap(find.text('Tamu merusak kursi ruangan').first);
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Ganti rugi · Menunggu pembayaran'), findsOneWidget);
    expect(find.textContaining('Bukti dari Alden Pratama'), findsOneWidget);
    expect(find.text('Terima'), findsOneWidget);
    expect(find.text('Tolak'), findsOneWidget);
    expect(find.text('Bebaskan ganti rugi'), findsOneWidget);
    expect(find.text('Tanggapan penyewa'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('penyewa: bayar sisa tagihan setelah admin menerbitkan QRIS', (
    t,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('plugins.flutter.io/image_picker'),
          (_) async => null,
        );
    final db = deps.backend!;
    final b = db.bookings.values.firstWhere(
      (x) => x.status == BookingStatus.partiallyPaid,
    );
    final sisa = b.totalAmount - b.paidAmount;
    final email = db.profiles[b.renterId]!.email;
    db.issueTopupQris(adminId: SeedData.adminId, bookingId: b.id);
    await deps.auth.signIn(email: email, password: 'rapatin-demo');
    await t.pumpWidget(MaterialApp(home: PembayaranScreen(bookingId: b.id)));
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Bayar sisa tagihan'), findsOneWidget);
    expect(find.textContaining(rupiah(sisa)), findsWidgets);
    // Penyewa tak lagi mengisi nominal transfer.
    expect(find.textContaining('Nominal transfer'), findsNothing);
    expect(t.takeException(), isNull);
  });

  group('interaksi (ketuk)', () {
    void bukti(dynamic db, Dispute d) {
      db.disputes[d.id] = d;
    }

    Future<AdminStore> pasangAdmin(WidgetTester t) async {
      await deps.auth.signIn(
        email: 'admin@rapatin.id',
        password: 'rapatin-demo',
      );
      final store = AdminStore(deps.admin, segarkanTiap: null);
      await t.runAsync(store.muat);
      addTearDown(store.dispose);
      t.view.physicalSize = const Size(1500, 1600);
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
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Tamu merusak kursi ruangan').first);
      await t.pump(const Duration(milliseconds: 300));
      return store;
    }

    Payment menunggu(Dispute d) => Payment(
      id: Ids.of('payment', 91),
      bookingId: bookingId,
      disputeId: d.id,
      proofPath: 'payment-proofs/x/91.jpg',
      proofHash: 'h91',
      senderBank: 'BCA',
      senderAccountName: 'Alden Pratama',
      uploadedAt: now,
    );

    testWidgets('admin: Terima menetapkan nominal; nominal salah ditolak', (
      t,
    ) async {
      final db = deps.backend!;
      final d = laporan(
        status: DisputeStatus.resolved,
        ganti: 200000,
        renterResponded: now,
      );
      bukti(db, d);
      db.payments[Ids.of('payment', 91)] = menunggu(d);
      await pasangAdmin(t);
      final nominal = find.widgetWithText(
        TextField,
        'Nominal masuk (maks. ${rupiah(200000)})',
      );
      await t.enterText(nominal, '500000'); // melebihi sisa
      await t.tap(find.text('Terima'));
      await t.pump();
      expect(find.textContaining('Isi nominal 1–'), findsOneWidget);
      expect(db.disputes[d.id]!.damagesPaid, 0);
      await t.enterText(nominal, '150000');
      await t.tap(find.text('Terima'));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(db.disputes[d.id]!.damagesPaid, 150000);
      expect(db.payments[Ids.of('payment', 91)]!.status, PaymentStatus.valid);
    });

    testWidgets('admin: Tolak wajib alasan; Bebaskan mencabut tagihan', (
      t,
    ) async {
      final db = deps.backend!;
      final d = laporan(
        status: DisputeStatus.resolved,
        ganti: 200000,
        renterResponded: now,
      );
      bukti(db, d);
      db.payments[Ids.of('payment', 91)] = menunggu(d);
      await pasangAdmin(t);
      await t.tap(find.text('Tolak'));
      await t.pump();
      expect(find.text('Isi alasan penolakan.'), findsOneWidget);
      expect(db.payments[Ids.of('payment', 91)]!.status, PaymentStatus.pending);
      await t.enterText(
        find.widgetWithText(TextField, 'Alasan pembebasan'),
        'Kasus damai',
      );
      await t.tap(find.text('Bebaskan ganti rugi'));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(db.disputes[d.id]!.damagesWaivedAt, isNotNull);
    });

    testWidgets('penyewa: Tanggapi laporan mengirim tanggapan sekali', (
      t,
    ) async {
      final db = deps.backend!;
      final d = laporan();
      bukti(db, d);
      await deps.auth.signIn(email: pemilik(), password: 'rapatin-demo');
      late BookingView v;
      await t.runAsync(() async => v = await deps.bookings.byId(bookingId));
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PartnerReportSection(view: v, dispute: d),
            ),
          ),
        ),
      );
      await t.tap(find.text('Tanggapi laporan'));
      await t.pumpAndSettle();
      final kirim = find.widgetWithText(FilledButton, 'Kirim tanggapan');
      expect(t.widget<FilledButton>(kirim).onPressed, isNull);
      await t.enterText(
        find.byType(TextField).first,
        'Kursinya sudah goyah dari awal',
      );
      await t.pump();
      expect(t.widget<FilledButton>(kirim).onPressed, isNotNull);
      await t.tap(kirim);
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 300));
      expect(
        db.disputes[d.id]!.renterResponse,
        'Kursinya sudah goyah dari awal',
      );
    });

    testWidgets('penyewa: sheet bayar ganti rugi menuntut bukti, bank, nama', (
      t,
    ) async {
      final db = deps.backend!;
      final d = laporan(
        status: DisputeStatus.resolved,
        ganti: 200000,
        renterResponded: now,
      );
      bukti(db, d);
      await deps.auth.signIn(email: pemilik(), password: 'rapatin-demo');
      late BookingView v;
      await t.runAsync(() async => v = await deps.bookings.byId(bookingId));
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: PartnerReportSection(view: v, dispute: d),
            ),
          ),
        ),
      );
      await t.tap(find.text('Bayar ganti rugi').last);
      await t.pumpAndSettle();
      expect(find.textContaining(rupiah(200000)), findsWidgets);
      final kirim = find.widgetWithText(FilledButton, 'Kirim bukti bayar');
      expect(t.widget<FilledButton>(kirim).onPressed, isNull);
    });

    testWidgets('mitra: dialog ganti rugi mengembalikan nominal / tanpa', (
      t,
    ) async {
      int? hasil = -1;
      await t.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (c) => TextButton(
              onPressed: () async => hasil = await showDialog<int?>(
                context: c,
                builder: (_) => const GantiRugiDialog(),
              ),
              child: const Text('buka'),
            ),
          ),
        ),
      );
      await t.tap(find.text('buka'));
      await t.pumpAndSettle();
      expect(
        t
            .widget<FilledButton>(find.widgetWithText(FilledButton, 'Minta'))
            .onPressed,
        isNull,
      );
      await t.enterText(find.byType(TextField), '250000');
      await t.pump();
      await t.tap(find.text('Minta'));
      await t.pumpAndSettle();
      expect(hasil, 250000);
      await t.tap(find.text('buka'));
      await t.pumpAndSettle();
      await t.tap(find.text('Tanpa ganti rugi'));
      await t.pumpAndSettle();
      expect(hasil, 0, reason: '0 = kirim laporan tanpa ganti rugi');
      // Batal / ketuk di luar dialog = laporan tidak dikirim (null).
      await t.tap(find.text('buka'));
      await t.pumpAndSettle();
      await t.tap(find.text('Batal'));
      await t.pumpAndSettle();
      expect(hasil, isNull);
    });
  });
}
