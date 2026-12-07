import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../widgets/toast.dart';
import 'bagikan.dart';
import 'image_saver_stub.dart'
    if (dart.library.js_interop) 'image_saver_web.dart';

/// Simpan gambar: web = unduh berkas, HP = simpan ke galeri.
Future<void> simpanBerkas(
  BuildContext context, {
  required Uint8List data,
  required String nama,
}) async {
  final ok = await saveFileDirect(data, nama, 'image/png');
  if (!context.mounted) return;
  showToast(
    context,
    ok ? '$nama tersimpan.' : 'Gagal menyimpan. Periksa izin penyimpanan.',
    error: !ok,
  );
}

/// Buka menu bagikan sistem (WhatsApp dll).
Future<void> bagikanGambar(
  BuildContext context, {
  required Uint8List data,
  required String nama,
  String? teks,
}) => bagikanBerkas(
  context,
  data: data,
  nama: nama,
  mimeType: 'image/png',
  teks: teks,
);
