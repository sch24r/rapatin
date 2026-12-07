import 'dart:typed_data';

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/photo_store.dart';
import 'package:rapatin/core/storage/file_storage.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'upload mengembalikan path yang bisa dibaca & dimuat sebagai gambar',
    () async {
      final s = InMemoryFileStorage(PhotoStore());
      final path = await s.upload(
        StorageBucket.venueAssets,
        Uint8List.fromList([1, 2, 3]),
      );
      expect(s.bytesOf(path), [1, 2, 3]);
      expect(await s.read(path), [1, 2, 3]);
      expect(s.imageOf(path), isA<MemoryImage>());
    },
  );

  test('delete menghapus berkas; path asing diabaikan', () async {
    final s = InMemoryFileStorage(PhotoStore());
    final path = await s.upload(StorageBucket.avatars, Uint8List(2));
    await s.delete(path);
    expect(s.bytesOf(path), isNull);
    await s.delete('assets/images/x.jpg');
  });

  test('path bukan unggahan: URL → NetworkImage, selain itu AssetImage', () {
    final s = InMemoryFileStorage(PhotoStore());
    expect(s.imageOf('https://x.test/a.jpg'), isA<NetworkImage>());
    expect(s.imageOf('assets/images/a.jpg'), isA<AssetImage>());
  });

  test('nama bucket sama dengan bucket Supabase', () {
    expect(StorageBucket.values.map((b) => b.id).toSet(), {
      'venue-assets',
      'avatars',
      'payment-proofs',
      'dispute-evidence',
      'payout-proofs',
    });
  });
}
