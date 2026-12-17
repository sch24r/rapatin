import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:rapatin/admin/admin_store.dart';
import 'package:rapatin/admin/admin_theme.dart';
import 'package:rapatin/core/di/service_locator.dart';
import 'package:rapatin/features/mitra/partner_data.dart';

const kSandiDemo = 'rapatin-demo';
const kEmailAdmin = 'admin@rapatin.id';
const kEmailMitra = 'mitra1@rapatin.id';
const kEmailPenyewa = 'penyewa1@rapatin.id';

/// Pasang backend in-memory tanpa latensi (default sama dengan `dummy`).
void setupDummy({bool withQris = true}) => setupLocator(
  deps: AppDependencies.dummy(withQris: withQris, latency: Duration.zero),
);

/// Atur ukuran layar uji; dikembalikan otomatis saat test selesai.
void setLayar(WidgetTester t, double lebar, double tinggi, {double dpr = 1}) {
  t.view.physicalSize = Size(lebar, tinggi);
  t.view.devicePixelRatio = dpr;
  addTearDown(t.view.reset);
}

Future<void> masuk(String email) =>
    deps.auth.signIn(email: email, password: kSandiDemo);

/// Masuk sebagai mitra lalu muat data mitra (di luar zona fake-async).
Future<void> masukMitra(WidgetTester t, {String email = kEmailMitra}) =>
    t.runAsync(() async {
      await masuk(email);
      await partnerData.refresh();
    });

/// Masuk sebagai admin dan muat [AdminStore]; store dibuang otomatis.
/// [lewatRunAsync] false: `muat` dijalankan di zona fake-async test.
Future<AdminStore> bootAdmin(
  WidgetTester t, {
  Size? ukuran,
  bool lewatRunAsync = true,
}) async {
  await masuk(kEmailAdmin);
  final store = AdminStore(deps.admin, segarkanTiap: null);
  addTearDown(store.dispose);
  if (lewatRunAsync) {
    await t.runAsync(store.muat);
  } else {
    await store.muat();
  }
  if (ukuran != null) setLayar(t, ukuran.width, ukuran.height);
  return store;
}

/// Bungkus [halaman] dengan store dan tema admin.
Widget adminApp(AdminStore store, Widget halaman) =>
    ChangeNotifierProvider.value(
      value: store,
      child: MaterialApp(
        theme: AdminTheme.light(),
        home: Scaffold(body: halaman),
      ),
    );

/// Font uji lebih lebar dari font asli: abaikan galat overflow, fokus ke perilaku.
void abaikanOverflow() {
  final lama = FlutterError.onError;
  FlutterError.onError = (d) {
    if (d.exceptionAsString().contains('overflowed')) return;
    lama?.call(d);
  };
  addTearDown(() => FlutterError.onError = lama);
}

/// Beri waktu nyata (di luar fake-async) agar future backend in-memory selesai.
Future<void> tungguNyata(WidgetTester t, {int ms = 50}) =>
    t.runAsync(() => Future<void>.delayed(Duration(milliseconds: ms)));
