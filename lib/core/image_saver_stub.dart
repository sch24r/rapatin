import 'dart:typed_data';

import 'package:gal/gal.dart';

/// Android/iOS: simpan gambar langsung ke galeri. False bila gagal/ditolak.
Future<bool> saveFileDirect(Uint8List data, String name, String mime) async {
  try {
    if (!await Gal.hasPermission()) {
      if (!await Gal.requestPermission()) return false;
    }
    await Gal.putImageBytes(data, name: name.replaceAll(RegExp(r'\.\w+$'), ''));
    return true;
  } catch (_) {
    return false;
  }
}
