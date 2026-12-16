// SEMENTARA (audit UI). Hapus setelah audit.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/app/router.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/core/theme/app_theme.dart';
import 'package:rapatin/data/dummy/in_memory_backend.dart';
import 'package:rapatin/domain/enums.dart';

final _out = File(
  '/tmp/claude-1000/-home-takanami-Dev-mobile-rapatin/05088099-02be-4a87-a715-3f774b430602/scratchpad/edge.txt',
);
void _log(String s) => _out.writeAsStringSync('$s\n', mode: FileMode.append);

Future<void> _run(
  WidgetTester t,
  String email,
  List<String> Function(InMemoryBackend db, String uid) routes,
) async {
  setupLocator(deps: AppDependencies.dummy(latency: Duration.zero));
  await deps.auth.signIn(email: email, password: 'rapatin-demo');
  final uid = deps.auth.currentUser!.id;
  final db = deps.backend as InMemoryBackend;
  final router = buildAppRouter();
  t.view.physicalSize = const Size(430, 900);
  t.view.devicePixelRatio = 1;
  final lama = FlutterError.onError;
  var errs = <String>[];
  FlutterError.onError = (d) {
    final s = d.exceptionAsString().split('\n').first;
    if (s.contains('overflowed') || s.contains('google_fonts')) return;
    errs.add(s);
  };
  await t.pumpWidget(
    MaterialApp.router(theme: AppTheme.light(), routerConfig: router),
  );
  await t.pump(const Duration(seconds: 1));
  for (final r in routes(db, uid)) {
    errs = [];
    router.go(r);
    for (var i = 0; i < 6; i++) {
      await t.pump(const Duration(milliseconds: 300));
    }
    final ex = t.takeException();
    if (ex != null) errs.add('EXC ${ex.toString().split('\n').first}');
    final loc = router.routerDelegate.currentConfiguration.uri.toString();
    final texts = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data ?? (e.widget as Text).textSpan?.toPlainText() ?? '')
        .where((s) => s.trim().isNotEmpty)
        .take(10)
        .join(' | ');
    _log('$email  $r\n   -> $loc\n   texts: $texts\n   errors: ${errs.toSet().join(' ;; ')}');
  }
  FlutterError.onError = lama;
  await t.pumpWidget(const SizedBox());
  router.dispose();
  t.view.reset();
  await t.pump(const Duration(seconds: 6));
}

void main() {
  testWidgets('penyewa edge', (t) async {
    await _run(t, 'penyewa1@rapatin.id', (db, uid) {
      final mine = db.bookings.values.where((b) => b.renterId == uid).toList();
      final other = db.bookings.values.firstWhere((b) => b.renterId != uid);
      final notDone = mine.firstWhere((b) => b.status != BookingStatus.completed);
      final unpaid = mine.where((b) => b.status == BookingStatus.awaitingPayment || b.status == BookingStatus.pendingConfirmation).toList();
      final v = db.venues.values.first;
      return [
        '/penyewa?tab=9',
        '/penyewa?tab=-1',
        '/penyewa?tab=abc',
        '/booking/${other.id}',
        '/bayar/${other.id}',
        '/kuitansi/${other.id}',
        '/rating/${other.id}',
        '/booking/tidak-ada',
        '/bayar/tidak-ada',
        '/kuitansi/tidak-ada',
        '/rating/tidak-ada',
        '/rating/${notDone.id}',
        for (final u in unpaid) '/kuitansi/${u.id}',
        '/tempat/tidak-ada',
        '/slot/${v.id}?ruang=tidak-ada',
        '/checkout/${v.id}',
        '/checkout/${v.id}?ruang=${v.rooms.first.id}&mulai=2020-01-01T10:00:00&selesai=2020-01-01T12:00:00',
        '/checkout/${v.id}?ruang=${v.rooms.first.id}&mulai=2027-01-01T12:00:00&selesai=2027-01-01T10:00:00',
        '/profil-organisasi?id=tidak-ada',
        '/profil-organisasi',
        '/ulasan/tidak-ada',
        '/mitra/ulasan/${v.id}',
        '/peran',
        '/login?peran=mitra',
        '/register',
        '/mitra/daftar',
        '/atur-sandi',
        '/bantuan?peran=mitra',
      ];
    });
  });
  testWidgets('mitra edge', (t) async {
    await _run(t, 'mitra1@rapatin.id', (db, uid) {
      final ids = db.venues.values.where((v) => v.partnerId == uid).map((v) => v.id).toSet();
      final other = db.bookings.values.firstWhere((b) => !ids.contains(b.venueId));
      return [
        '/mitra?tab=9',
        '/mitra?tab=-1',
        '/mitra/booking/${other.id}',
        '/mitra/booking/tidak-ada',
        '/mitra/ruang?id=tidak-ada',
        '/mitra/promo/baru?id=tidak-ada',
        '/mitra/ulasan/tidak-ada',
        '/mitra/ulasan/${db.venues.values.firstWhere((v) => v.partnerId != uid).id}',
        '/mitra/data-tempat',
        '/mitra/daftar',
        '/tempat/${db.venues.values.first.id}',
        '/bantuan?peran=penyewa',
        '/penyewa',
      ];
    });
  });
  testWidgets('mitra5 (pending) edge', (t) async {
    await _run(t, 'mitra5@rapatin.id', (db, uid) => [
      '/mitra',
      '/mitra?tab=1',
      '/mitra?tab=2',
      '/mitra?tab=3',
      '/mitra?tab=4',
      '/mitra/pendapatan',
      '/mitra/promo',
      '/mitra/ruang',
    ]);
  });
}
