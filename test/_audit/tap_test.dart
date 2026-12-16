// SEMENTARA (audit UI). Hapus setelah audit.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show debugDefaultTargetPlatformOverride, TargetPlatform;
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:rapatin/app.dart';
import 'package:rapatin/widgets/common.dart';
import 'package:rapatin/app/router.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/theme/app_theme.dart';
import 'package:rapatin/data/dummy/in_memory_backend.dart';
import 'package:rapatin/domain/enums.dart';
import 'package:rapatin/features/mitra/partner_data.dart';
import 'package:rapatin/features/penyewa/renter_data.dart';

import 'shot_test.dart' as shot;

const _s =
    '/tmp/claude-1000/-home-takanami-Dev-mobile-rapatin/05088099-02be-4a87-a715-3f774b430602/scratchpad';

Future<(GoRouter, GlobalKey, List<String>)> _boot(WidgetTester t, String email, {void Function(InMemoryBackend db)? prep}) async {
  resetPartnerData();
  resetRenterData();
  setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
  prep?.call(deps.backend as InMemoryBackend);
  await deps.auth.signIn(email: email, password: 'rapatin-demo');
  final router = buildAppRouter();
  final key = GlobalKey();
  t.view.physicalSize = const Size(360, 760);
  t.view.devicePixelRatio = 1;
  final errs = <String>[];
  final orig = FlutterError.onError;
  addTearDown(() => FlutterError.onError = orig);
  FlutterError.onError = (d) => errs.add(d.exceptionAsString().split('\n').first);
  await t.pumpWidget(RepaintBoundary(
    key: key,
    child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router, debugShowCheckedModeBanner: false),
  ));
  await t.pump(const Duration(seconds: 1));
  return (router, key, errs);
}

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 8; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

Future<void> _png(WidgetTester t, GlobalKey key, String name) async {
  final b = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  await t.runAsync(() async {
    final img = await b.toImage(pixelRatio: 1);
    final bd = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_s/shots/$name.png').writeAsBytesSync(bd!.buffer.asUint8List());
  });
}

void main() {
  setUpAll(() => shot.loadFontsForAudit());
  final out = StringBuffer();
  tearDownAll(() => File('$_s/tap.txt').writeAsStringSync(out.toString()));

  testWidgets('F1 kuitansi button', (t) async {
    final (router, key, errs) = await _boot(t, 'penyewa1@rapatin.id');
    final db = deps.backend as InMemoryBackend;
    final uid = deps.auth.currentUser!.id;
    final b = db.bookings.values.firstWhere((b) =>
        b.renterId == uid && b.status == BookingStatus.paid);
    router.go('/booking/${b.id}');
    await _settle(t);
    final btn = find.text('Kuitansi');
    out.writeln('F1 booking=${b.id} buttonFound=${btn.evaluate().length}');
    if (btn.evaluate().isNotEmpty) {
      await t.ensureVisible(btn.first);
      await t.pump();
      await t.tap(btn.first, warnIfMissed: false);
      await _settle(t);
    }
    final ex = t.takeException();
    out.writeln('F1 loc=${router.routerDelegate.currentConfiguration.uri} exception=${ex.toString().split('\n').first} errs=${errs.toSet()}');
    await _png(t, key, 'tap_f1');
    await t.pumpWidget(const SizedBox());
    router.dispose();
    await t.pump(const Duration(seconds: 6));
  });

  String loc(GoRouter r) => r.routerDelegate.currentConfiguration.uri.toString();
  List<String> texts() => find.byType(Text).evaluate().map((e) => (e.widget as Text).data).whereType<String>().take(25).toList();

  testWidgets('R1 rating sudah dinilai + R2 pop deep link', (t) async {
    final (router, key, errs) = await _boot(t, 'penyewa1@rapatin.id');
    final db = deps.backend as InMemoryBackend;
    final uid = deps.auth.currentUser!.id;
    final done = db.bookings.values.where((b) => b.renterId == uid && b.status == BookingStatus.completed).toList();
    final rated = done.where((b) => db.ratings.containsKey(b.id)).toList();
    final unrated = done.where((b) => !db.ratings.containsKey(b.id)).toList();
    out.writeln('R completed=${done.length} rated=${rated.map((b) => b.code)} unrated=${unrated.map((b) => b.code)}');
    if (rated.isNotEmpty) {
      router.go('/rating/${rated.first.id}');
      await _settle(t);
      out.writeln('R1 ${rated.first.code} loc=${loc(router)} texts=${texts()}');
      await t.tap(find.byTooltip('5 bintang'));
      await t.pump();
      await t.tap(find.text('Kirim rating'));
      await _settle(t);
      out.writeln('R1 after submit loc=${loc(router)} texts=${texts()} ex=${t.takeException()}');
    }
    if (unrated.isNotEmpty) {
      router.go('/rating/${unrated.first.id}');
      await _settle(t);
      await t.tap(find.byTooltip('4 bintang'));
      await t.pump();
      await t.tap(find.text('Kirim rating'));
      await _settle(t);
      out.writeln('R2 ${unrated.first.code} after submit loc=${loc(router)} texts=${texts()} ex=${t.takeException()?.toString().split('\n').first}');
      await _png(t, key, 'tap_r2');
    }
    out.writeln('R errs=${errs.toSet()}');
    await t.pumpWidget(const SizedBox());
    router.dispose();
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('R1 rating sudah dinilai', (t) async {
    final (router, key, errs) = await _boot(t, 'penyewa1@rapatin.id');
    final db = deps.backend as InMemoryBackend;
    final uid = deps.auth.currentUser!.id;
    final b = db.bookings.values.firstWhere((b) => b.renterId == uid && b.status == BookingStatus.completed);
    await deps.bookings.rate(b.id, 4, const [], 'oke', anonymous: false);
    router.go('/penyewa');
    await _settle(t);
    router.push('/rating/${b.id}');
    await _settle(t);
    out.writeln('R1 ${b.code} rated=${db.ratings.containsKey(b.id)} texts=${texts()}');
    await _png(t, key, 'tap_r1');
    if (find.byTooltip('5 bintang').evaluate().isEmpty) {
      await t.pumpWidget(const SizedBox());
      router.dispose();
      await t.pump(const Duration(seconds: 6));
      return;
    }
    await t.tap(find.byTooltip('5 bintang'));
    await t.pump();
    await t.tap(find.text('Kirim rating'));
    for (var i = 0; i < 4; i++) { await t.pump(const Duration(milliseconds: 300)); }
    out.writeln('R1 resubmit loc=${loc(router)} texts=${texts()}');
    await _png(t, key, 'tap_r1');
    await t.pumpWidget(const SizedBox());
    router.dispose();
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('J1 blokir slot slider ke ujung', (t) async {
    final (router, key, errs) = await _boot(t, 'mitra1@rapatin.id');
    router.go('/mitra?tab=2');
    await _settle(t);
    await t.tap(find.widgetWithText(FilledButton, 'Blokir slot'));
    await _settle(t);
    final rs = find.byType(RangeSlider);
    final r = t.getRect(rs);
    out.writeln('J1 slider=${rs.evaluate().length} rect=$r');
    // thumb kanan ke ujung, lalu thumb kiri ke ujung kanan
    final g = await t.startGesture(Offset(r.left + 24 + (r.width - 48) * (6 / 12), r.center.dy));
    for (var i = 0; i < 20; i++) {
      await g.moveBy(const Offset(10, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g.up();
    await t.pump();
    final g2 = await t.startGesture(Offset(r.left + 24 + (r.width - 48) * (4 / 12), r.center.dy));
    for (var i = 0; i < 30; i++) {
      await g2.moveBy(const Offset(10, 0));
      await t.pump(const Duration(milliseconds: 16));
    }
    await g2.up();
    await _settle(t);
    out.writeln('J1 texts=${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).whereType<String>().where((x) => x.contains('·')).toList()} ex=${t.takeException()?.toString().split('\n').first} errs=${errs.toSet()}');
    await _png(t, key, 'tap_j1');
    await t.pumpWidget(const SizedBox());
    router.dispose();
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('C1 form batal dibayar sebagian', (t) async {
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    final db0 = deps.backend as InMemoryBackend;
    final pp = db0.bookings.values.firstWhere((b) => b.status == BookingStatus.partiallyPaid);
    final em = db0.profiles[pp.renterId]!.email;
    final (router, key, errs) = await _boot(t, em);
    final db = deps.backend as InMemoryBackend;
    final b = db.bookings[pp.id]!;
    out.writeln('C1 akun=$em ${b.code} total=${b.totalAmount} paid=${b.paidAmount}');
    router.go('/penyewa');
    await _settle(t);
    router.push('/booking/${b.id}');
    await _settle(t);
    final btn = find.text('Batalkan & minta refund');
    await t.scrollUntilVisible(btn, 200, scrollable: find.byType(Scrollable).first);
    await t.pump();
    out.writeln('C1 btn=${btn.evaluate().length} loc=${loc(router)} texts=${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).whereType<String>().toList()}');
    if (btn.evaluate().isNotEmpty) {
      await t.ensureVisible(btn.first);
      await t.pump();
      await t.tap(btn.first);
      await _settle(t);
      final all = find.byType(Text).evaluate().map((e) => (e.widget as Text).data).whereType<String>().toList();
      final i = all.indexWhere((x) => x.startsWith('Dibayar'));
      out.writeln('C1 sheet=${i < 0 ? all : all.sublist(i, i + 6)}');
      await _png(t, key, 'tap_c1');
    }
    await t.pumpWidget(const SizedBox());
    router.dispose();
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('M1 mitra terima dari deep link', (t) async {
    var em = 'mitra1@rapatin.id';
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    final db0 = deps.backend as InMemoryBackend;
    final pend = db0.bookings.values.where((b) => b.status == BookingStatus.pendingConfirmation).toList();
    if (pend.isNotEmpty) em = db0.profiles[db0.venues[pend.first.venueId]!.partnerId]!.email;
    out.writeln('M1 akun=$em');
    final (router, key, errs) = await _boot(t, em);
    final db = deps.backend as InMemoryBackend;
    final uid = deps.auth.currentUser!.id;
    final p = db.bookings.values.where((b) => db.venues[b.venueId]!.partnerId == uid && b.status == BookingStatus.pendingConfirmation).toList();
    out.writeln('M1 pending=${p.map((b) => b.code)}');
    if (p.isNotEmpty) {
      router.go('/mitra/booking/${p.first.id}');
      await _settle(t);
      await t.tap(find.text('Terima booking'));
      await _settle(t);
      out.writeln('M1 after terima loc=${loc(router)} status=${db.bookings[p.first.id]!.status} texts=${texts()} ex=${t.takeException()?.toString().split('\n').first}');
      await _png(t, key, 'tap_m1');
    }
    out.writeln('M1 errs=${errs.toSet()}');
    await t.pumpWidget(const SizedBox());
    router.dispose();
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('N1 notif lama ke /bayar', (t) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    final (router, key, errs) = await _boot(t, 'penyewa1@rapatin.id');
    final db = deps.backend as InMemoryBackend;
    final uid = deps.auth.currentUser!.id;
    final b = db.bookings.values.firstWhere((b) => b.renterId == uid && b.status == BookingStatus.paid);
    router.go('/bayar/${b.id}');
    await _settle(t);
    out.writeln('N1 ${b.code} loc=${loc(router)} texts=${texts()} buttons=${find.byType(ButtonStyleButton).evaluate().length}');
    await _png(t, key, 'tap_n1');
    await t.pumpWidget(const SizedBox());
    router.dispose();
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('F11 date picker', (t) async {
    final (router, key, errs) = await _boot(t, 'penyewa1@rapatin.id');
    router.go('/penyewa');
    await _settle(t);
    final f = find.text('Tanggal');
    out.writeln('F11 tanggalFound=${f.evaluate().length}');
    if (f.evaluate().isNotEmpty) {
      await t.tap(f.first, warnIfMissed: false);
      await _settle(t);
    }
    out.writeln('F11 texts=${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).whereType<String>().take(40).toList()}');
    out.writeln('F11 errs=${errs.toSet()}');
    await _png(t, key, 'tap_f11');
    await t.pumpWidget(const SizedBox());
    router.dispose();
    await t.pump(const Duration(seconds: 6));
  });

  List<String> allTexts() => find.byType(Text).evaluate().map((e) => (e.widget as Text).data).whereType<String>().toList();
  Future<void> done(WidgetTester t, GoRouter router) async {
    await t.pumpWidget(const SizedBox());
    router.dispose();
    await t.pump(const Duration(seconds: 6));
  }

  testWidgets('B1 chip chat menghapus draf', (t) async {
    final (router, key, errs) = await _boot(t, 'penyewa1@rapatin.id');
    router.go('/penyewa');
    await _settle(t);
    router.push('/bantuan/chat?peran=penyewa');
    await _settle(t);
    await t.enterText(find.byType(TextField), 'Draf pesan panjang saya');
    await t.pump();
    final chips = find.byType(ActionChip);
    final label = ((t.widget<ActionChip>(chips.first).label) as Text).data;
    await t.tap(chips.first);
    await _settle(t);
    out.writeln('B1 chip="$label" input="${t.widget<TextField>(find.byType(TextField)).controller!.text}" texts=${allTexts().where((x) => x == label || x.contains('Draf')).toList()}');
    await _png(t, key, 'tap_b1');
    await done(t, router);
  });

  testWidgets('P1 pendapatan tombol Isi rekening', (t) async {
    final (router, key, errs) = await _boot(t, 'mitra1@rapatin.id', prep: (db) {
      final e = db.profiles.entries.firstWhere((e) => e.value.email == 'mitra1@rapatin.id');
      db.profiles[e.key] = e.value.copyWith(payoutAccount: null);
    });
    router.go('/mitra');
    await _settle(t);
    router.push('/mitra/pendapatan');
    await _settle(t);
    final isi = find.widgetWithText(TextButton, 'Isi');
    out.writeln('P1 isi=${isi.evaluate().length} banner=${allTexts().where((x) => x.contains('rekening') || x.contains('Rekening')).toList()}');
    if (isi.evaluate().isNotEmpty) {
      await t.tap(isi);
      await _settle(t);
      out.writeln('P1 after loc=${loc(router)} texts=${allTexts().take(12).toList()}');
      await _png(t, key, 'tap_p1');
    }
    await done(t, router);
  });

  testWidgets('U1 snackbar validasi di balik sheet balas', (t) async {
    final (router, key, errs) = await _boot(t, 'mitra1@rapatin.id');
    final db = deps.backend as InMemoryBackend;
    final uid = deps.auth.currentUser!.id;
    final v = db.venues.values.firstWhere((v) => v.partnerId == uid);
    router.go('/mitra');
    await _settle(t);
    router.push('/mitra/ulasan/${v.id}');
    await _settle(t);
    final balas = find.textContaining('alas');
    out.writeln('U1 tombol=${find.widgetWithText(TextButton, 'Balas').evaluate().length + find.widgetWithText(TextButton, 'Ubah balasan').evaluate().length}');
    final lap = find.widgetWithText(TextButton, 'Laporkan');
    if (lap.evaluate().isNotEmpty) {
      await t.tap(lap.first);
      await _settle(t);
      await t.tap(find.text('Kirim laporan'));
      await _settle(t);
      await _png(t, key, 'tap_u1b');
      out.writeln('U1 snackbar=${find.byType(SnackBar).evaluate().length} galatInline=${find.text('Jelaskan alasannya (minimal 10 karakter).').evaluate().length} ex=${t.takeException()}');
      await t.enterText(find.byType(TextField).last, 'Ulasan ini berisi kata kasar');
      await t.tap(find.text('Kirim laporan'));
      await _settle(t);
      final th = await t.runAsync(() => deps.support.mine());
      out.writeln('U2ui threads=${th!.map((x) => '${x.subject}:${x.messages.length}')}');
      await _png(t, key, 'tap_u1');
    }
    await done(t, router);
  });

  testWidgets('U2 laporan ulasan vs chat admin', (t) async {
    final (router, key, errs) = await _boot(t, 'mitra1@rapatin.id');
    await deps.support.open(subject: 'Pertanyaan pencairan', body: 'Halo admin, kapan dana cair?');
    final before = await deps.support.mine();
    await deps.support.open(subject: 'Laporan ulasan · X', body: 'Mitra melaporkan ulasan yang dinilai melanggar.');
    final after = await deps.support.mine();
    out.writeln('U2 threads before=${before.map((x) => x.subject)} after=${after.map((x) => x.subject)}');
    router.go('/mitra');
    await _settle(t);
    router.push('/bantuan/chat?peran=mitra');
    await _settle(t);
    out.writeln('U2 chat menampilkan: ${allTexts().where((x) => x.contains('dana cair') || x.contains('melaporkan')).toList()}');
    await done(t, router);
  });

  testWidgets('A1 register galat di bawah sandi', (t) async {
    final (router, key, errs) = await _boot(t, 'penyewa1@rapatin.id');
    await deps.auth.signOut();
    router.go('/register');
    await _settle(t);
    final f = find.byType(TextField);
    out.writeln('A1 fields=${f.evaluate().length}');
    await t.enterText(f.at(0), 'Budi Santoso');
    await t.enterText(f.at(1), 'penyewa2@rapatin.id');
    await t.enterText(f.at(3), 'ITS');
    await t.enterText(f.at(4), 'rahasia123');
    await t.tap(find.text('Daftar').last);
    await _settle(t);
    out.writeln('A1 loc=${loc(router)} texts=${allTexts().where((x) => x.length > 15).toList()}');
    await _png(t, key, 'tap_a1');
    await done(t, router);
  });

  testWidgets('A2 lupa sandi dibuka langsung lalu Kembali', (t) async {
    final (router, key, errs) = await _boot(t, 'penyewa1@rapatin.id');
    await deps.auth.signOut();
    router.go('/lupa-password');
    await _settle(t);
    await t.enterText(find.byType(TextField).first, 'penyewa1@rapatin.id');
    await t.tap(find.text('Kirim tautan reset'));
    await _settle(t);
    await t.tap(find.text('Kembali ke Masuk'));
    await _settle(t);
    out.writeln('A2 loc=${loc(router)} texts=${allTexts().take(6).toList()} errs=${errs.toSet()}');
    await done(t, router);
  });

  testWidgets('K1 kuitansi dibayar sebagian', (t) async {
    final (router, key, errs) = await _boot(t, 'penyewa4@rapatin.id');
    final db = deps.backend as InMemoryBackend;
    final b = db.bookings.values.firstWhere((b) => b.status == BookingStatus.partiallyPaid);
    out.writeln('K1 ${b.code} paidAt=${b.paidAt} total=${b.totalAmount} paid=${b.paidAmount}');
    router.go('/penyewa');
    await _settle(t);
    router.push('/booking/${b.id}');
    await _settle(t);
    final k = find.text('Kuitansi');
    await t.scrollUntilVisible(k, 200, scrollable: find.byType(Scrollable).first, maxScrolls: 15).catchError((_) {});
    out.writeln('K1 tombolKuitansi=${k.evaluate().length}');
    router.push('/kuitansi/${b.id}');
    await _settle(t);
    final a = allTexts();
    final i = a.indexOf('Total dibayar');
    out.writeln('K1 kuitansi ${i < 0 ? a.take(10).toList() : a.sublist(i, i + 2)} tgl=${a.indexOf('Tanggal bayar') < 0 ? '-' : a[a.indexOf('Tanggal bayar') + 1]}');
    await _png(t, key, 'tap_k1');
    await done(t, router);
  });

  testWidgets('F11b picker di app asli', (t) async {
    resetPartnerData();
    resetRenterData();
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    await deps.auth.signIn(email: 'penyewa1@rapatin.id', password: 'rapatin-demo');
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    final key = GlobalKey();
    await t.pumpWidget(RepaintBoundary(key: key, child: const RapatinApp()));
    for (var i = 0; i < 20; i++) { await t.pump(const Duration(milliseconds: 300)); }
    final ctx = t.element(find.byType(Navigator).first);
    out.writeln('F11b locale=${Localizations.localeOf(ctx)}');
    showDatePicker(context: ctx, initialDate: DateTime(2026, 12, 19), firstDate: DateTime(2026), lastDate: DateTime(2027));
    await _settle(t);
    out.writeln('F11b texts=${allTexts().where((x) => x.contains('Des') || x.contains('Dec') || x.length == 1).take(12).toList()}');
    await _png(t, key, 'tap_f11b');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });

  testWidgets('A1b register email terdaftar', (t) async {
    final (router, key, errs) = await _boot(t, 'penyewa1@rapatin.id');
    await deps.auth.signOut();
    router.go('/register');
    await _settle(t);
    final f = find.byType(TextField);
    await t.enterText(f.at(0), 'Budi Santoso');
    await t.enterText(f.at(1), 'penyewa2@rapatin.id');
    await t.enterText(f.at(2), '081234567890');
    await t.enterText(f.at(3), 'ITS');
    await t.enterText(f.at(4), 'rahasia123');
    await t.tap(find.text('Daftar').last);
    await _settle(t);
    await t.drag(find.byType(Scrollable).first, const Offset(0, 400));
    await _settle(t);
    out.writeln('A1b texts=${allTexts().where((x) => x.contains('terdaftar') || x.contains('Daftar sebagai')).toList()}');
    await _png(t, key, 'tap_a1b');
    await done(t, router);
  });

  testWidgets('X register saat sudah masuk', (t) async {
    final (router, key, errs) = await _boot(t, 'penyewa1@rapatin.id');
    router.go('/register');
    await _settle(t);
    out.writeln('X register loc=${loc(router)} texts=${allTexts().take(3).toList()}');
    router.go('/penyewa?tab=9');
    await _settle(t);
    out.writeln('X tab9 texts=${allTexts().take(3).toList()} errs=${errs.toSet()}');
    router.go('/halaman-tidak-ada');
    await _settle(t);
    out.writeln('X 404 texts=${allTexts().take(4).toList()}');
    router.go('/booking/tidak-ada');
    await _settle(t);
    out.writeln('X booking404 texts=${allTexts().take(4).toList()} back=${find.byType(AppBackButton).evaluate().length} scaffold=${find.byType(Scaffold).evaluate().length}');
    await _png(t, key, 'tap_x404');
    router.go('/booking/00000007-0000-4000-8000-000000000002');
    await _settle(t);
    out.writeln('X booking milik orang lain texts=${allTexts().take(3).toList()}');
    router.go('/kuitansi/00000007-0000-4000-8000-000000000003');
    await _settle(t);
    out.writeln('X kuitansi belum bayar texts=${allTexts().take(3).toList()}');
    router.go('/profil-organisasi?id=tidak-ada');
    await _settle(t);
    out.writeln('X org bogus texts=${allTexts().take(3).toList()}');
    router.go('/checkout/00000003-0000-4000-8000-000000000001?ruang=00000004-0000-4000-8000-000000000001&mulai=2027-01-01T12:00:00&selesai=2027-01-01T10:00:00');
    await _settle(t);
    out.writeln('X checkout terbalik texts=${allTexts().take(3).toList()}');
    router.go('/bantuan?peran=mitra');
    await _settle(t);
    out.writeln('X bantuan texts=${allTexts().take(2).toList()}');
    await done(t, router);
  });

  testWidgets('Y mitra deep links', (t) async {
    final (router, key, errs) = await _boot(t, 'mitra1@rapatin.id');
    router.go('/mitra/ruang?id=tidak-ada');
    await _settle(t);
    out.writeln('Y ruang bogus texts=${allTexts().take(3).toList()}');
    router.go('/mitra/promo/baru?id=tidak-ada');
    await _settle(t);
    out.writeln('Y promo bogus texts=${allTexts().take(3).toList()}');
    router.go('/mitra/ulasan/00000003-0000-4000-8000-000000000002');
    await _settle(t);
    out.writeln('Y ulasan venue lain texts=${allTexts().take(3).toList()}');
    router.go('/mitra?tab=-1');
    await _settle(t);
    out.writeln('Y tab-1 errs=${errs.toSet()} texts=${allTexts().take(2).toList()}');
    await done(t, router);
  });
}
