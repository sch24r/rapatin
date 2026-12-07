import 'dart:typed_data';

import 'package:flutter/widgets.dart';

/// Penyimpan foto unggahan untuk mode dummy: byte disimpan di memori dan
/// dirujuk lewat path `local/<n>.jpg`. Pada integrasi Supabase, path menunjuk
/// objek Storage (`venue-assets`) dan dimuat lewat URL.
class PhotoStore {
  final _bytes = <String, Uint8List>{};
  var _n = 0;

  String put(Uint8List data) {
    final path = 'local/${_n++}.jpg';
    _bytes[path] = data;
    return path;
  }

  Uint8List? get(String path) => _bytes[path];
}

final photoStore = PhotoStore();

/// Provider gambar untuk path foto: unggahan lokal, URL, atau aset bawaan.
ImageProvider photoProvider(String path) {
  final b = photoStore.get(path);
  if (b != null) return MemoryImage(b);
  if (path.startsWith('http')) return NetworkImage(path);
  return AssetImage(path);
}
