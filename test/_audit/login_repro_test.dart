import 'shot_test.dart' as shot;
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

void main() {
  setUpAll(() => shot.loadFontsForAudit());
  testWidgets('L1 login peran salah + back', (t) async {
    resetPartnerData();
    resetRenterData();
    setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
    final router = buildAppRouter();
    final log = <String>[];
    deps.auth.addListener(() => log.add('AUTH NOTIFY user=${deps.auth.currentUser?.role}'));
    String loc() => router.routeInformationProvider.value.uri.toString();
    router.routerDelegate.addListener(() => log.add(loc()));
    t.view.physicalSize = const Size(360, 760);
    t.view.devicePixelRatio = 1;
    await t.pumpWidget(MaterialApp.router(theme: AppTheme.light(), routerConfig: router));
    router.go('/peran');
    for (var i = 0; i < 8; i++) { await t.pump(const Duration(milliseconds: 300)); }
    router.push('/login?peran=mitra');
    for (var i = 0; i < 8; i++) { await t.pump(const Duration(milliseconds: 300)); }
    log.add('--- di login mitra, canPop=${router.canPop()}');
    log.add('texts=${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).take(12).toList()} edit=${find.byType(EditableText).evaluate().length}');
    final f = find.byType(EditableText);
    if (f.evaluate().isEmpty) { File('/tmp/claude-1000/-home-takanami-Dev-mobile-rapatin/05088099-02be-4a87-a715-3f774b430602/scratchpad/l1.txt').writeAsStringSync(log.join('\\n')); return; }
    await t.enterText(f.at(0), 'penyewa1@rapatin.id');
    await t.enterText(f.at(1), 'rapatin-demo');
    await t.tap(find.text('Masuk').last, warnIfMissed: false);
    for (var i = 0; i < 6; i++) { await t.pump(const Duration(milliseconds: 100)); log.add('t$i ${loc()} cfg=${router.routerDelegate.currentConfiguration.uri} last=${router.routerDelegate.currentConfiguration.last.matchedLocation} user=${deps.auth.currentUser?.role}'); }
    await t.pump(const Duration(seconds: 1));
    log.add('--- akhir ${loc()} user=${deps.auth.currentUser?.role} salahPeran=${find.textContaining('terdaftar sebagai').evaluate().length}');
    log.add('canPop=${router.canPop()} backBtn=${find.byType(AppBackButton).evaluate().length}');
    if (find.byType(AppBackButton).evaluate().isNotEmpty) { await t.tap(find.byType(AppBackButton).first, warnIfMissed: false); for (var i = 0; i < 6; i++) { await t.pump(const Duration(milliseconds: 300)); } log.add('setelah tap back: ${loc()} user=${deps.auth.currentUser?.role} texts=${find.byType(Text).evaluate().map((e) => (e.widget as Text).data).take(6).toList()}'); }
    File('/tmp/claude-1000/-home-takanami-Dev-mobile-rapatin/05088099-02be-4a87-a715-3f774b430602/scratchpad/l1.txt').writeAsStringSync(log.join('\n'));
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 6));
  });
}
