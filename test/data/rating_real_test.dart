import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/data/dummy/in_memory_backend.dart';
import 'package:rapatin/data/dummy/seed_data.dart';

void main() {
  test('rating tempat dihitung dari ulasan seed, tanpa ulasan = 0', () {
    final b = InMemoryBackend();
    SeedData.load(b, now: DateTime(2026, 12, 15, 10));
    for (final v in b.venues.values) {
      final vals = [
        for (final e in b.ratings.entries)
          if (b.booking(e.key).venueId == v.id && e.value.hiddenAt == null)
            e.value.value,
      ];
      expect(v.ratingCount, vals.length, reason: v.name);
      if (vals.isEmpty) expect(v.rating, 0, reason: v.name);
    }
  });
}
