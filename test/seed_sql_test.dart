import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/seed_sql.dart';

void main() {
  test('supabase/seed.sql sama dengan hasil tool/gen_seed.dart', () {
    final committed = File('supabase/seed.sql').readAsStringSync();
    expect(
      committed,
      buildSeedSql(),
      reason:
          'Jalankan `flutter test tool/gen_seed.dart` lalu commit seed.sql.',
    );
  });

  test('supabase/seed_no_qris.sql sama dengan hasil tool/gen_seed.dart', () {
    expect(
      File('supabase/seed_no_qris.sql').readAsStringSync(),
      buildNoQrisSeedSql(),
      reason: 'Jalankan `flutter test tool/gen_seed.dart` lalu commit.',
    );
  });

  test('supabase/seed_minimal.sql sama dengan hasil tool/gen_seed.dart', () {
    expect(
      File('supabase/seed_minimal.sql').readAsStringSync(),
      buildMinimalSeedSql(),
      reason: 'Jalankan `flutter test tool/gen_seed.dart` lalu commit.',
    );
  });
}
