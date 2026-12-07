import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import '../photo_store.dart';

/// Bucket penyimpanan berkas. Nama sama dengan bucket Supabase Storage
/// (`supabase/migrations/…07_storage.sql` dan `…09_archive.sql`).
enum StorageBucket {
  venueAssets('venue-assets'),
  avatars('avatars'),
  paymentProofs('payment-proofs'),
  disputeEvidence('dispute-evidence'),
  payoutProofs('payout-proofs');

  const StorageBucket(this.id);
  final String id;
}

/// Penyimpanan berkas terpisah dari repository data, supaya UI tidak peduli
/// apakah berkas ada di memori (dummy) atau Supabase Storage.
///
/// Path yang dikembalikan disimpan di kolom (mis. `venues.photos`,
/// `profiles.avatar_path`): bentuk `<bucket>/<uid>/<nama>`. Upload harus
/// selesai SEBELUM baris disimpan; hapus berkas hanya setelah baris diubah.
abstract interface class FileStorage {
  /// Unggah [bytes] ke [bucket] milik pengguna yang sedang masuk. Mengembalikan
  /// path untuk disimpan. [ext] tanpa titik (jpg/png/webp).
  Future<String> upload(
    StorageBucket bucket,
    Uint8List bytes, {
    String ext = 'jpg',
  });

  /// Hapus berkas. Path yang tidak dikenal diabaikan (aset bawaan).
  Future<void> delete(String path);

  /// Gambar untuk [path]: unggahan lokal, URL (publik/bertanda tangan), atau
  /// aset bawaan.
  ImageProvider imageOf(String path);

  /// Byte langsung bila tersedia tanpa jaringan (dummy); null bila jarak jauh.
  Uint8List? bytesOf(String path);

  /// Ambil byte berkas (mengunduh bila jarak jauh). Null bila tidak ada.
  Future<Uint8List?> read(String path);
}

/// Dummy: berkas di memori (`photoStore`), path `local/<n>.jpg`.
class InMemoryFileStorage implements FileStorage {
  InMemoryFileStorage(this._store);
  final PhotoStore _store;

  @override
  Future<String> upload(
    StorageBucket bucket,
    Uint8List bytes, {
    String ext = 'jpg',
  }) async => _store.put(bytes);

  @override
  Future<void> delete(String path) async => _store.remove(path);

  @override
  ImageProvider imageOf(String path) {
    final b = _store.get(path);
    if (b != null) return MemoryImage(b);
    if (path.startsWith('http')) return NetworkImage(path);
    return AssetImage(path);
  }

  @override
  Uint8List? bytesOf(String path) => _store.get(path);

  @override
  Future<Uint8List?> read(String path) async => _store.get(path);
}
