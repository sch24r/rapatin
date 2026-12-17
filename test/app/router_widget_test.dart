import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:go_router/go_router.dart';
import 'package:rapatin/app/router.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/theme/app_theme.dart';
import 'package:rapatin/features/penyewa/penyewa_shell.dart';

Future<GoRouter> _pump(WidgetTester t, {bool masuk = false}) async {
  // Font uji lebih lebar dari font asli: abaikan overflow, fokus ke rute.
  final lama = FlutterError.onError;
  FlutterError.onError = (d) {
    if (d.exceptionAsString().contains('overflowed')) return;
    lama?.call(d);
  };
  addTearDown(() => FlutterError.onError = lama);
  setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
  if (masuk) {
    await deps.auth.signIn(
      email: 'penyewa1@rapatin.id',
      password: 'rapatin-demo',
    );
  }
  final router = buildAppRouter();
  addTearDown(router.dispose);
  t.view.physicalSize = const Size(430, 900);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
  );
  return router;
}

String _loc(GoRouter r) => r.routerDelegate.currentConfiguration.uri.toString();

void main() {
  testWidgets('anonim membuka deep link → diarahkan ke login membawa tujuan', (
    t,
  ) async {
    final router = await _pump(t);
    router.go('/booking/abc');
    await t.pump();
    await t.pump();
    final uri = Uri.parse(_loc(router));
    expect(uri.path, '/login');
    expect(uri.queryParameters['dari'], '/booking/abc');
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('penyewa membuka /mitra → kembali ke beranda penyewa', (t) async {
    final router = await _pump(t, masuk: true);
    router.go('/mitra/pendapatan');
    await t.pump();
    await t.pump();
    expect(_loc(router), '/penyewa');
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('keluar saat di halaman privat → ke login', (t) async {
    final router = await _pump(t, masuk: true);
    router.go('/bantuan?peran=penyewa');
    await t.pump();
    await deps.auth.signOut();
    await t.pump();
    await t.pump();
    expect(Uri.parse(_loc(router)).path, '/login');
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('setelah keluar, tombol kembali di login membuka layar peran', (
    t,
  ) async {
    final router = await _pump(t, masuk: true);
    router.go('/penyewa');
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await deps.auth.signOut();
    await t.pump();
    await t.pump();
    expect(Uri.parse(_loc(router)).path, '/login');
    await t.tap(find.byIcon(LucideIcons300.chevronLeft));
    await t.pump();
    await t.pump();
    expect(Uri.parse(_loc(router)).path, '/peran');
    await t.pumpWidget(const SizedBox());
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets(
    'ganti tab penyewa tercatat di URL dan state shell dipakai ulang',
    (t) async {
      final router = await _pump(t, masuk: true);
      router.go('/penyewa');
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      final before = t.state(find.byType(PenyewaShell));
      await t.tap(find.text('Cari'));
      await t.pump();
      await t.pump(const Duration(seconds: 1));
      expect(_loc(router), '/penyewa?tab=1');
      expect(t.state(find.byType(PenyewaShell)), same(before));
      router.go('/penyewa?tab=0');
      await t.pump();
      expect(t.state(find.byType(PenyewaShell)), same(before));
      await t.pumpWidget(const SizedBox());
      await t.pump(const Duration(seconds: 5));
    },
  );
}
