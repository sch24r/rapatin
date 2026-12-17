import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

/// Binding uji khusus untuk meredam log galat offline `google_fonts` saat
/// `flutter test` (aset font tidak dibundel di `assets/`).
class _RapatinTestBinding extends AutomatedTestWidgetsFlutterBinding {
  // Referensi fungsi harus tetap sama setiap kali getter dibaca agar
  // `debugAssertAllFoundationVarsUnset` lolos (`debugPrint == debugPrintOverride`).
  static void _filteredDebugPrint(String? message, {int? wrapWidth}) {
    if (message != null &&
        (message.startsWith('Error: google_fonts was unable to load font ') ||
            message.contains('packages/google_fonts/example/test') ||
            message.contains(
              'https://github.com/flutter/flutter/issues/new/choose',
            ))) {
      return;
    }
    debugPrintSynchronously(message, wrapWidth: wrapWidth);
  }

  @override
  DebugPrintCallback get debugPrintOverride => _filteredDebugPrint;
}

/// Konfigurasi global `flutter test`: nonaktifkan unduh font saat runtime dan
/// pasang [_RapatinTestBinding] agar output uji tetap bersih.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  _RapatinTestBinding();
  GoogleFonts.config.allowRuntimeFetching = false;
  await testMain();
}
