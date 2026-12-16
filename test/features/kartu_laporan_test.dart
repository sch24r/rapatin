import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/photo_store.dart';
import 'package:rapatin/data/dummy/ids.dart';
import 'package:rapatin/domain/booking.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/features/mitra/mitra_booking_screens.dart';
import 'package:rapatin/features/penyewa/status_screens.dart';
import 'package:rapatin/widgets/kartu_laporan.dart';

/// Kedua pihak membaca laporan, foto bukti, dan tanggapan; tombol tanggapi
/// hanya selama tenggat 24 jam.
void main() {
  final png = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR4nGP4z8DwHwAFAAH/q842iQAAAABJRU5ErkJggg==',
  );
  late DateTime now;

  Dispute laporan({
    UserRole pelapor = UserRole.renter,
    Duration umur = const Duration(hours: 2),
    bool ditanggapi = false,
  }) {
    final renter = pelapor == UserRole.renter;
    return Dispute(
      id: Ids.of('dispute', 95),
      bookingId: Ids.of('booking', 7),
      reporterId: 'x',
      reporterRole: pelapor,
      description: renter ? 'Ruangan kotor sekali' : 'Tamu merusak kursi',
      evidencePaths: const [
        'dispute-evidence/u/a.jpg',
        'dispute-evidence/u/b.jpg',
      ],
      partnerResponse: ditanggapi && renter ? 'Sudah dibersihkan' : null,
      partnerEvidencePaths: ditanggapi && renter
          ? const ['dispute-evidence/m/c.jpg']
          : const [],
      partnerRespondedAt: ditanggapi && renter ? now : null,
      renterResponse: ditanggapi && !renter ? 'Itu sudah rusak' : null,
      renterEvidencePaths: ditanggapi && !renter
          ? const ['dispute-evidence/r/d.jpg']
          : const [],
      renterRespondedAt: ditanggapi && !renter ? now : null,
      openedAt: now.subtract(umur),
    );
  }

  setUp(() {
    now = DateTime.now();
    for (final p in [
      'dispute-evidence/u/a.jpg',
      'dispute-evidence/u/b.jpg',
      'dispute-evidence/m/c.jpg',
      'dispute-evidence/r/d.jpg',
    ]) {
      photoStore.putAt(p, Uint8List.fromList(png));
    }
  });

  Future<void> pump(WidgetTester t, Dispute d, UserRole viewer) => t.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          // Jam acuan tes (widget memakai jam app bila tidak diberi).
          child: KartuLaporan(dispute: d, viewer: viewer, now: now),
        ),
      ),
    ),
  );

  group('KartuLaporan', () {
    testWidgets(
      'mitra yang dilaporkan: laporan penyewa + 2 foto, belum menanggapi',
      (t) async {
        await pump(t, laporan(), UserRole.partner);
        expect(find.textContaining('Laporan penyewa'), findsOneWidget);
        expect(find.text('Ruangan kotor sekali'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('bukti-dispute-evidence/u/a.jpg')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('bukti-dispute-evidence/u/b.jpg')),
          findsOneWidget,
        );
        expect(find.textContaining('Tanggapanmu'), findsOneWidget);
        expect(find.textContaining('Belum menanggapi'), findsOneWidget);
      },
    );

    testWidgets(
      'mitra yang sudah menanggapi: melihat isi dan foto tanggapannya',
      (t) async {
        await pump(t, laporan(ditanggapi: true), UserRole.partner);
        expect(find.text('Sudah dibersihkan'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('bukti-dispute-evidence/m/c.jpg')),
          findsOneWidget,
        );
        expect(find.textContaining('Belum menanggapi'), findsNothing);
      },
    );

    testWidgets('penyewa pelapor: laporanmu + tanggapan mitra + fotonya', (
      t,
    ) async {
      await pump(t, laporan(ditanggapi: true), UserRole.renter);
      expect(find.textContaining('Laporanmu'), findsOneWidget);
      expect(find.textContaining('Tanggapan mitra'), findsOneWidget);
      expect(find.text('Sudah dibersihkan'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('bukti-dispute-evidence/m/c.jpg')),
        findsOneWidget,
      );
    });

    testWidgets('penyewa yang dilaporkan mitra: laporan mitra + fotonya', (
      t,
    ) async {
      await pump(t, laporan(pelapor: UserRole.partner), UserRole.renter);
      expect(find.textContaining('Laporan mitra'), findsOneWidget);
      expect(find.text('Tamu merusak kursi'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('bukti-dispute-evidence/u/a.jpg')),
        findsOneWidget,
      );
      expect(find.textContaining('Tanggapanmu'), findsOneWidget);
    });

    testWidgets('mitra pelapor: tanggapan penyewa + fotonya terlihat', (
      t,
    ) async {
      await pump(
        t,
        laporan(pelapor: UserRole.partner, ditanggapi: true),
        UserRole.partner,
      );
      expect(find.textContaining('Laporanmu'), findsOneWidget);
      expect(find.textContaining('Tanggapan penyewa'), findsOneWidget);
      expect(find.text('Itu sudah rusak'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('bukti-dispute-evidence/r/d.jpg')),
        findsOneWidget,
      );
    });

    testWidgets('lewat 24 jam tanpa tanggapan: dinyatakan tidak menanggapi', (
      t,
    ) async {
      await pump(t, laporan(umur: const Duration(hours: 30)), UserRole.partner);
      expect(
        find.textContaining('Kamu tidak menanggapi sampai batas'),
        findsOneWidget,
      );
      expect(find.textContaining('Belum menanggapi'), findsNothing);
    });

    testWidgets('foto bisa diketuk dan diperbesar', (t) async {
      await pump(t, laporan(), UserRole.partner);
      await t.tap(find.byKey(const ValueKey('bukti-dispute-evidence/u/a.jpg')));
      await t.pump();
      expect(find.byType(InteractiveViewer), findsOneWidget);
    });
  });

  group('layar nyata (backend dummy)', () {
    late String mitra;
    late String penyewa;
    late String bid;

    setUp(() {
      setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
      final db = deps.backend!;
      bid = Ids.of('booking', 7);
      final b = db.booking(bid);
      penyewa = db.profiles[b.renterId]!.email;
      mitra = db.profiles[db.venues[b.venueId]!.partnerId]!.email;
    });

    void simpan(Dispute d) {
      final b = deps.backend!.booking(bid);
      deps.backend!.disputes[d.id] = d.copyWith(
        bookingId: bid,
        reporterId: d.reporterRole == UserRole.renter
            ? b.renterId
            : deps.backend!.venues[b.venueId]!.partnerId,
      );
    }

    testWidgets('mitra: dalam tenggat → lihat foto laporan + tombol tanggapi', (
      t,
    ) async {
      simpan(laporan());
      await deps.auth.signIn(email: mitra, password: 'rapatin-demo');
      await t.pumpWidget(
        MaterialApp(home: MitraDetailBookingScreen(bookingId: bid)),
      );
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('kartu-laporan')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(
        find.byKey(const ValueKey('bukti-dispute-evidence/u/a.jpg')),
        findsOneWidget,
      );
      expect(find.text('Tanggapi laporan'), findsOneWidget);
    });

    testWidgets('mitra: lewat 24 jam → tombol tanggapi hilang', (t) async {
      simpan(laporan(umur: const Duration(hours: 30)));
      await deps.auth.signIn(email: mitra, password: 'rapatin-demo');
      await t.pumpWidget(
        MaterialApp(home: MitraDetailBookingScreen(bookingId: bid)),
      );
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('kartu-laporan')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Tanggapi laporan'), findsNothing);
      expect(find.textContaining('Kamu tidak menanggapi'), findsOneWidget);
    });

    testWidgets(
      'mitra: setelah menanggapi → isi tanggapannya tampil, tombol hilang',
      (t) async {
        simpan(laporan(ditanggapi: true));
        await deps.auth.signIn(email: mitra, password: 'rapatin-demo');
        await t.pumpWidget(
          MaterialApp(home: MitraDetailBookingScreen(bookingId: bid)),
        );
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.byKey(const ValueKey('kartu-laporan')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Sudah dibersihkan'), findsOneWidget);
        expect(find.text('Tanggapi laporan'), findsNothing);
      },
    );

    testWidgets(
      'penyewa pelapor: banner tidak menyuruh menunggu bila mitra sudah menanggapi',
      (t) async {
        simpan(laporan(ditanggapi: true));
        await deps.auth.signIn(email: penyewa, password: 'rapatin-demo');
        await t.pumpWidget(
          MaterialApp(home: DetailBookingScreen(bookingId: bid)),
        );
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.byKey(const ValueKey('kartu-laporan')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.textContaining('Mitra sudah menanggapi'), findsOneWidget);
        expect(find.textContaining('Mitra menanggapi sebelum'), findsNothing);
      },
    );

    testWidgets(
      'penyewa pelapor: detail booking memuat laporan, foto, tanggapan mitra',
      (t) async {
        simpan(laporan(ditanggapi: true));
        await deps.auth.signIn(email: penyewa, password: 'rapatin-demo');
        await t.pumpWidget(
          MaterialApp(home: DetailBookingScreen(bookingId: bid)),
        );
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.byKey(const ValueKey('kartu-laporan')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Ruangan kotor sekali'), findsOneWidget);
        expect(find.text('Sudah dibersihkan'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('bukti-dispute-evidence/m/c.jpg')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'penyewa terlapor: melihat laporan mitra + foto sebelum menanggapi',
      (t) async {
        simpan(laporan(pelapor: UserRole.partner));
        await deps.auth.signIn(email: penyewa, password: 'rapatin-demo');
        await t.pumpWidget(
          MaterialApp(home: DetailBookingScreen(bookingId: bid)),
        );
        await t.pumpAndSettle();
        await t.scrollUntilVisible(
          find.byKey(const ValueKey('kartu-laporan')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Tamu merusak kursi'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('bukti-dispute-evidence/u/a.jpg')),
          findsOneWidget,
        );
        expect(find.text('Tanggapi laporan'), findsOneWidget);
      },
    );
  });
}
