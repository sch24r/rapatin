import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/data/dummy/ids.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/features/mitra/mitra_laporan_saya_screen.dart';
import 'package:rapatin/features/mitra/mitra_shell.dart';
import 'package:rapatin/features/mitra/partner_data.dart';

void main() {
  late String bid;
  late String mitra;

  setUp(() {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    final db = deps.backend!;
    bid = Ids.of('booking', 7);
    mitra = db.venues[db.booking(bid).venueId]!.partnerId;
  });

  Dispute d(
    String n, {
    UserRole oleh = UserRole.renter,
    DateTime? buka,
    DateTime? partner,
    DateTime? penyewa,
    DisputeStatus status = DisputeStatus.open,
    int? ganti,
    int dibayar = 0,
  }) => Dispute(
    id: Ids.of('dispute', int.parse(n)),
    bookingId: bid,
    reporterId: oleh == UserRole.partner
        ? mitra
        : deps.backend!.booking(bid).renterId,
    reporterRole: oleh,
    description: 'Laporan $n',
    status: status,
    partnerRespondedAt: partner,
    renterRespondedAt: penyewa,
    damagesAmount: ganti,
    damagesPaid: dibayar,
    openedAt: buka ?? DateTime.now().subtract(const Duration(hours: 2)),
  );

  BookingView view(List<Dispute> ds) => deps.backend!
      .view(deps.backend!.booking(bid), as_: UserRole.partner)
      .copyWith(disputes: ds);

  group('RingkasanLaporanMitra', () {
    test('kosong tanpa sengketa', () {
      expect(RingkasanLaporanMitra([view([])], DateTime.now()).kosong, isTrue);
    });

    test(
      'sengketa penyewa belum ditanggapi dan belum lewat → perlu ditanggapi',
      () {
        final r = RingkasanLaporanMitra([
          view([d('81')]),
        ], DateTime.now());
        expect(r.perluDitanggapi, hasLength(1));
        expect(r.menungguHasil, isEmpty);
      },
    );

    test('lewat tenggat 24 jam: tak bisa ditanggapi lagi → menunggu hasil', () {
      final lama = DateTime.now().subtract(const Duration(hours: 30));
      final r = RingkasanLaporanMitra([
        view([d('82', buka: lama)]),
      ], DateTime.now());
      expect(r.perluDitanggapi, isEmpty);
      expect(r.menungguHasil, hasLength(1));
    });

    test('sudah ditanggapi → menunggu hasil, bukan perlu ditanggapi', () {
      final r = RingkasanLaporanMitra([
        view([d('83', partner: DateTime.now())]),
      ], DateTime.now());
      expect(r.perluDitanggapi, isEmpty);
      expect(r.menungguHasil, hasLength(1));
    });

    test(
      'laporan mitra: menunggu penyewa, dan ganti rugi belum lunas dihitung',
      () {
        final r = RingkasanLaporanMitra([
          view([
            d('84', oleh: UserRole.partner),
            d(
              '85',
              oleh: UserRole.partner,
              status: DisputeStatus.resolved,
              ganti: 200000,
              dibayar: 50000,
            ),
            d(
              '86',
              oleh: UserRole.partner,
              status: DisputeStatus.resolved,
              ganti: 100000,
              dibayar: 100000,
            ),
          ]),
        ], DateTime.now());
        expect(r.menungguHasil, hasLength(1));
        expect(r.gantiRugiBelumLunas, hasLength(1));
      },
    );

    test('urut dari tenggat terdekat', () {
      final r = RingkasanLaporanMitra([
        view([
          d('87', buka: DateTime.now().subtract(const Duration(hours: 1))),
          d('88', buka: DateTime.now().subtract(const Duration(hours: 10))),
        ]),
      ], DateTime.now());
      expect(r.perluDitanggapi.first.$2.description, 'Laporan 88');
    });
  });

  testWidgets('beranda mitra menampilkan kartu "perlu ditanggapi"', (t) async {
    deps.backend!.disputes[Ids.of('dispute', 89)] = d('89');
    await t.runAsync(() async {
      await deps.auth.signIn(
        email: deps.backend!.profiles[mitra]!.email,
        password: 'rapatin-demo',
      );
      await partnerData.refresh();
    });
    t.view.physicalSize = const Size(720, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MitraBerandaTab(onBooking: () {})),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Laporan & sengketa'), findsOneWidget);
    expect(find.text('1 perlu ditanggapi'), findsOneWidget);
  });

  testWidgets('beranda mitra tanpa laporan: kartu tidak ada', (t) async {
    await t.runAsync(() async {
      await deps.auth.signIn(
        email: deps.backend!.profiles[mitra]!.email,
        password: 'rapatin-demo',
      );
      await partnerData.refresh();
    });
    t.view.physicalSize = const Size(720, 2400);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(body: MitraBerandaTab(onBooking: () {})),
      ),
    );
    await t.pump(const Duration(milliseconds: 300));
    expect(find.text('Laporan & sengketa'), findsNothing);
  });
}
