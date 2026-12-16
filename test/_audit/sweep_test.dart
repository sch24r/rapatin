// SEMENTARA (audit UI). Hapus setelah audit.
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/app/router.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/theme/app_text.dart';
import 'package:rapatin/core/theme/app_theme.dart';
import 'package:rapatin/data/dummy/in_memory_backend.dart';
import 'package:rapatin/features/mitra/partner_data.dart';
import 'package:rapatin/features/penyewa/renter_data.dart';

const _fontDir =
    '/tmp/claude-1000/-home-takanami-Dev-mobile-rapatin/05088099-02be-4a87-a715-3f774b430602/scratchpad/fonts';

Future<void> _loadFonts() async {
  GoogleFonts.config.allowRuntimeFetching = false;
  const s = '/tmp/claude-1000/-home-takanami-Dev-mobile-rapatin/05088099-02be-4a87-a715-3f774b430602/scratchpad';
  Future<void> one(String fam, String path) async {
    final l = FontLoader(fam);
    final b = File(path).readAsBytesSync();
    l.addFont(Future.value(ByteData.view(b.buffer)));
    await l.load();
  }
  for (final w in [400, 500, 600, 700, 800]) {
    final f = '$s/fonts/pjs_$w.ttf';
    await one(w == 400 ? 'PlusJakartaSans_regular' : 'PlusJakartaSans_$w', f);
  }
  final all = FontLoader(AppText.family!);
  for (final w in [400, 500, 600, 700, 800]) {
    final b = File('$s/fonts/pjs_$w.ttf').readAsBytesSync();
    all.addFont(Future.value(ByteData.view(b.buffer)));
  }
  await all.load();
  const luc = '/home/takanami/.pub-cache/hosted/pub.dev/lucide_icons_flutter-4.0.5/assets/build_font';
  for (final w in [100, 200, 300, 400, 500, 600]) {
    await one('packages/lucide_icons_flutter/Lucide$w', '$luc/LucideVariable-w$w.ttf');
  }
  await one('MaterialIcons', '/home/takanami/Dev/mobile/demo_praktikum2/build/flutter_assets/fonts/MaterialIcons-Regular.otf');
}

final _out = File(
  '/tmp/claude-1000/-home-takanami-Dev-mobile-rapatin/05088099-02be-4a87-a715-3f774b430602/scratchpad/sweep.txt',
);

void _log(String s) => _out.writeAsStringSync('$s\n', mode: FileMode.append);

Future<void> _sweep(
  WidgetTester t,
  String email,
  List<String> Function(InMemoryBackend db, String uid) routes,
  Size size, {
  double scale = 1,
}) async {
  resetPartnerData();
  resetRenterData();
  setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
  await deps.auth.signIn(email: email, password: 'rapatin-demo');
  final uid = deps.auth.currentUser!.id;
  final db = deps.backend as InMemoryBackend;
  final router = buildAppRouter();
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  t.platformDispatcher.textScaleFactorTestValue = scale;
  String cur = '';
  final seen = <String>{};
  final lama = FlutterError.onError;
  FlutterError.onError = (d) {
    final ex = d.exceptionAsString();
    if (ex.contains('google_fonts') || ex.contains('GoogleFonts')) return;
    final first = ex.split('\n').first;
    String where = '';
    final full = d.toString();
    final m = RegExp(r'lib/[\w/]+\.dart:\d+:\d+').allMatches(full);
    where = m.map((x) => x.group(0)).toSet().take(3).join(', ');
    final key = '$cur|$first|$where';
    if (seen.add(key)) {
      _log(
        '[${size.width.toInt()}x${size.height.toInt()} s$scale] $email $cur :: $first @ $where',
      );
    }
  };
  await t.pumpWidget(
    MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
  );
  await t.pump(const Duration(seconds: 1));
  for (final r in routes(db, uid)) {
    cur = r;
    router.go(r);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    final scrollables = find.byType(Scrollable);
    for (final e in scrollables.evaluate().take(3).toList()) {
      try {
        await t.drag(
          find.byWidget(e.widget).first,
          const Offset(0, -3000),
          warnIfMissed: false,
        );
        await t.pump(const Duration(milliseconds: 300));
      } catch (_) {}
    }
    final ex = t.takeException();
    if (ex != null) {
      final s = ex.toString().split('\n').first;
      if (seen.add('$cur|ex|$s')) {
        _log(
          '[${size.width.toInt()}x${size.height.toInt()} s$scale] $email $cur :: EXC $s',
        );
      }
    }
    _log('  visited $r');
    final loc = router.routerDelegate.currentConfiguration.uri.toString();
    if (Uri.parse(loc).path != Uri.parse(r).path) {
      _log('[redir] $email $r -> $loc');
    }
  }
  FlutterError.onError = lama;
  await t.pumpWidget(const SizedBox());
  router.dispose();
  t.view.reset();
  t.platformDispatcher.clearTextScaleFactorTestValue();
  await t.pump(const Duration(seconds: 6));
}

List<String> _penyewa(InMemoryBackend db, String uid) {
  final mine = db.bookings.values.where((b) => b.renterId == uid).toList();
  final venues = db.venues.values.toList();
  return [
    for (var i = 0; i < 4; i++) '/penyewa?tab=$i',
    for (final v in venues) '/tempat/${v.id}',
    for (final v in venues) '/slot/${v.id}',
    for (final v in venues.take(3)) '/ulasan/${v.id}',
    '/akun/favorit',
    for (final b in mine) '/booking/${b.id}',
    for (final b in mine) '/bayar/${b.id}',
    for (final b in mine) '/kuitansi/${b.id}',
    for (final b in mine) '/rating/${b.id}',
    '/notifikasi',
    '/akun/edit',
    '/akun/peringatan',
    '/bantuan?peran=penyewa',
    '/bantuan/chat?peran=penyewa',
    '/profil-organisasi?baru=1',
    '/halaman-tidak-ada',
  ];
}

List<String> _mitra(InMemoryBackend db, String uid) {
  final venues = db.venues.values.where((v) => v.partnerId == uid).toList();
  final ids = venues.map((v) => v.id).toSet();
  final mine = db.bookings.values
      .where((b) => ids.contains(b.venueId))
      .toList();
  return [
    for (var i = 0; i < 5; i++) '/mitra?tab=$i',
    for (final b in mine) '/mitra/booking/${b.id}',
    '/mitra/notifikasi',
    '/mitra/ruang',
    for (final v in venues)
      for (final r in v.rooms) '/mitra/ruang?id=${r.id}',
    '/mitra/promo',
    '/mitra/promo/baru',
    '/mitra/menu-paket',
    '/mitra/foto-tempat',
    '/mitra/pendapatan',
    '/mitra/laporan',
    '/mitra/laporan-saya',
    '/mitra/penalti',
    '/mitra/akun/edit',
    '/mitra/rekening',
    '/mitra/detail-tempat',
    '/mitra/data-tempat',
    for (final v in venues) '/mitra/ulasan/${v.id}',
    '/bantuan?peran=mitra',
    '/bantuan/chat?peran=mitra',
  ];
}

void main() {
  setUpAll(_loadFonts);
  for (final sc in [1.3]) {
    const s = Size(360, 780);
    for (var i = 1; i <= 4; i++) {
      testWidgets('scale penyewa$i', (t) async {
        await _sweep(t, 'penyewa$i@rapatin.id', _penyewa, s, scale: sc);
      });
    }
    for (var i = 1; i <= 5; i++) {
      testWidgets('scale mitra$i', (t) async {
        await _sweep(t, 'mitra$i@rapatin.id', _mitra, s, scale: sc);
      });
    }
  }
  const sizes = <Size>[];
  for (final s in sizes) {
    for (var i = 1; i <= 4; i++) {
      testWidgets('penyewa$i ${s.width}', (t) async {
        await _sweep(t, 'penyewa$i@rapatin.id', _penyewa, s);
      });
    }
    for (var i = 1; i <= 5; i++) {
      testWidgets('mitra$i ${s.width}', (t) async {
        await _sweep(t, 'mitra$i@rapatin.id', _mitra, s);
      });
    }
  }
}
