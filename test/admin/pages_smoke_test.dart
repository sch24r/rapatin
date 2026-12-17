import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:rapatin/admin/pages/beranda_page.dart';
import 'package:rapatin/admin/pages/booking_page.dart';
import 'package:rapatin/admin/pages/chat_page.dart';
import 'package:rapatin/admin/pages/force_majeure_page.dart';
import 'package:rapatin/admin/pages/log_page.dart';
import 'package:rapatin/admin/pages/pengguna_page.dart';
import 'package:rapatin/admin/pages/pencairan_page.dart';
import 'package:rapatin/admin/pages/refund_page.dart';
import 'package:rapatin/admin/pages/sengketa_page.dart';
import 'package:rapatin/admin/pages/tempat_page.dart';
import 'package:rapatin/admin/pages/ulasan_page.dart';
import 'package:rapatin/admin/pages/verifikasi_page.dart';

import '../helpers/screen_harness.dart';

/// Setiap halaman admin harus tampil dari data seed bersama tanpa galat.
void main() {
  final pages = <String, Widget Function()>{
    'beranda': () => const BerandaPage(),
    'verifikasi': () => const VerifikasiPage(),
    'tempat': () => const TempatPage(),
    'refund': () => const RefundPage(),
    'pencairan': () => const PencairanPage(),
    'booking': () => const BookingPage(),
    'sengketa': () => const SengketaPage(),
    'force majeure': () => const ForceMajeurePage(),
    'log': () => const LogPage(),
    'pengguna': () => const PenggunaPage(),
    'chat': () => const ChatPage(),
    'ulasan': () => const UlasanPage(),
  };

  for (final e in pages.entries) {
    testWidgets('halaman ${e.key} tampil', (t) async {
      setupDummy();
      final store = await bootAdmin(
        t,
        ukuran: const Size(1500, 1000),
        lewatRunAsync: false,
      );
      await t.pumpWidget(adminApp(store, e.value()));
      await t.pump(const Duration(milliseconds: 300));
      expect(t.takeException(), isNull);
    });
  }
}
