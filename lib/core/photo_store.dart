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

  /// Simpan pada path tetap (bukti bayar/sengketa dummy).
  void putAt(String path, Uint8List data) => _bytes[path] = data;

  Uint8List? get(String path) => _bytes[path];

  void remove(String path) => _bytes.remove(path);
}

final photoStore = PhotoStore();

/// Resolver gambar aktif. Diatur `setupLocator` ke `deps.storage.imageOf`;
/// sebelum itu (mis. test widget tanpa locator) memakai jalur dummy.
ImageProvider Function(String path)? photoResolver;

/// Provider gambar untuk path foto: unggahan lokal, URL, atau aset bawaan.
ImageProvider photoProvider(String path) {
  final r = photoResolver;
  if (r != null) return r(path);
  final b = photoStore.get(path);
  if (b != null) return MemoryImage(b);
  if (path.startsWith('http')) return NetworkImage(path);
  return AssetImage(path);
}
