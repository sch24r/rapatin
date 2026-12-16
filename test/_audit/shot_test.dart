// SEMENTARA (audit UI). Hapus setelah audit.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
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

const _s =
    '/tmp/claude-1000/-home-takanami-Dev-mobile-rapatin/05088099-02be-4a87-a715-3f774b430602/scratchpad';

Future<void> loadFontsForAudit() => _loadFonts();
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

/// Spesifikasi dari env AUDIT_SHOTS: baris "email|route|nama|scrollY".
void main() {
  setUpAll(_loadFonts);
  final spec = File('$_s/shots.txt').readAsLinesSync().where((l) => l.trim().isNotEmpty && !l.startsWith('#'));
  for (final line in spec) {
    final p = line.split('|');
    testWidgets(p[2], (t) async {
      resetPartnerData();
      setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
      final key = GlobalKey();
      if (p[0].isNotEmpty) {
        await deps.auth.signIn(email: p[0], password: 'rapatin-demo');
      }
      final db = deps.backend as InMemoryBackend;
      var route = p[1];
      // placeholder {b:STATUS} -> id booking pertama milik user dgn status itu
      route = route.replaceAllMapped(RegExp(r'\{b:(\w+)\}'), (m) {
        final uid = deps.auth.currentUser!.id;
        final mine = db.bookings.values.where((b) {
          final v = db.venues[b.venueId]!;
          return (b.renterId == uid || v.partnerId == uid) && b.status.name == m.group(1);
        });
        return mine.isEmpty ? 'NONE' : mine.first.id;
      });
      route = route.replaceAllMapped(RegExp(r'\{v:(\d+)\}'), (m) => db.venues.values.toList()[int.parse(m.group(1)!)].id);
      final router = buildAppRouter();
      final w = double.parse(p.length > 4 ? p[4] : '360');
      final h = double.parse(p.length > 5 ? p[5] : '760');
      t.view.physicalSize = Size(w, h);
      t.view.devicePixelRatio = 1;
      final lama = FlutterError.onError;
      final errs = <String>[];
      FlutterError.onError = (d) {
        final s = d.exceptionAsString().split('\n').first;
        if (!s.contains('google_fonts')) errs.add(s);
      };
      await t.pumpWidget(RepaintBoundary(
        key: key,
        child: MaterialApp.router(theme: AppTheme.light(), routerConfig: router, debugShowCheckedModeBanner: false),
      ));
      await t.pump(const Duration(seconds: 1));
      router.go(route);
      for (var i = 0; i < 8; i++) {
        await t.pump(const Duration(milliseconds: 250));
      }
      final dy = double.tryParse(p.length > 3 ? p[3] : '0') ?? 0;
      if (dy != 0) {
        final sc = find.byType(Scrollable);
        if (sc.evaluate().isNotEmpty) {
          await t.drag(sc.first, Offset(0, -dy), warnIfMissed: false);
          await t.pump(const Duration(milliseconds: 500));
        }
      }
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await t.runAsync(() async {
        final img = await boundary.toImage(pixelRatio: 1);
        final bd = await img.toByteData(format: ui.ImageByteFormat.png);
        File('$_s/shots/${p[2]}.png').writeAsBytesSync(bd!.buffer.asUint8List());
      });
      File('$_s/shots/${p[2]}.txt').writeAsStringSync('route=$route\nloc=${router.routerDelegate.currentConfiguration.uri}\nerrors=${errs.toSet().join('\n')}\n');
      FlutterError.onError = lama;
      await t.pumpWidget(const SizedBox());
      router.dispose();
      t.view.reset();
      await t.pump(const Duration(seconds: 6));
    });
  }
}
