import 'dart:async';
import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/supabase/supabase_support.dart';
import '../errors.dart';
import 'file_storage.dart';

/// Supabase Storage. Path yang disimpan di kolom: `<bucket>/<uid>/<berkas>`.
class SupabaseFileStorage implements FileStorage {
  SupabaseFileStorage(this._c);
  final SupabaseClient _c;
  final _rand = Random.secure();

  static const _mime = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
  };

  String _nama() {
    final b = List.generate(12, (_) => _rand.nextInt(256));
    return b.map((e) => e.toRadixString(16).padLeft(2, '0')).join();
  }

  /// `venue-assets/uid/x.jpg` → (bucket, `uid/x.jpg`); null bila bukan path Storage.
  static (String bucket, String name)? pisah(String path) {
    for (final b in StorageBucket.values) {
      final awal = '${b.id}/';
      if (path.startsWith(awal)) return (b.id, path.substring(awal.length));
    }
    return null;
  }

  @override
  Future<String> upload(
    StorageBucket bucket,
    Uint8List bytes, {
    String ext = 'jpg',
  }) => guard(() async {
    final uid = _c.auth.currentUser?.id;
    if (uid == null) throw RuleViolation.code('unauthenticated');
    final e = ext.toLowerCase();
    final mime = _mime[e];
    if (mime == null || bytes.isEmpty || bytes.length > 5 * 1024 * 1024) {
      throw RuleViolation.code('invalid_file');
    }
    final name = '$uid/${_nama()}.$e';
    await _c.storage
        .from(bucket.id)
        .uploadBinary(name, bytes, fileOptions: FileOptions(contentType: mime));
    return '${bucket.id}/$name';
  });

  @override
  Future<void> delete(String path) => guard(() async {
    final p = pisah(path);
    if (p == null) return; // aset bawaan / URL luar
    await _c.storage.from(p.$1).remove([p.$2]);
  });

  @override
  ImageProvider imageOf(String path) {
    if (path.startsWith('http')) return NetworkImage(path);
    final p = pisah(path);
    if (p == null) return AssetImage(path);
    final publik =
        p.$1 == StorageBucket.venueAssets.id ||
        p.$1 == StorageBucket.avatars.id;
    if (publik) {
      return NetworkImage(_c.storage.from(p.$1).getPublicUrl(p.$2));
    }
    return _GambarTerotentikasi(_c, p.$1, p.$2);
  }

  /// Dari Supabase selalu jarak jauh.
  @override
  Uint8List? bytesOf(String path) => null;

  @override
  Future<Uint8List?> read(String path) async {
    final p = pisah(path);
    if (p == null) return null;
    try {
      return await guard(() => _c.storage.from(p.$1).download(p.$2));
    } on RuleViolation {
      return null;
    }
  }
}

/// Gambar dari bucket privat: diunduh dengan sesi pengguna (RLS Storage).
class _GambarTerotentikasi extends ImageProvider<_GambarTerotentikasi> {
  const _GambarTerotentikasi(this._c, this.bucket, this.name);
  final SupabaseClient _c;
  final String bucket;
  final String name;

  @override
  Future<_GambarTerotentikasi> obtainKey(ImageConfiguration configuration) =>
      Future.value(this);

  @override
  ImageStreamCompleter loadImage(
    _GambarTerotentikasi key,
    ImageDecoderCallback decode,
  ) {
    return MultiFrameImageStreamCompleter(
      codec: _muat(decode),
      scale: 1,
      debugLabel: '$bucket/$name',
    );
  }

  Future<ui.Codec> _muat(ImageDecoderCallback decode) async {
    final data = await _c.storage.from(bucket).download(name);
    return decode(await ui.ImmutableBuffer.fromUint8List(data));
  }

  @override
  bool operator ==(Object other) =>
      other is _GambarTerotentikasi &&
      other.bucket == bucket &&
      other.name == name;

  @override
  int get hashCode => Object.hash(bucket, name);
}
