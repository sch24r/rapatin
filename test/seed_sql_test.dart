import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../tool/seed_sql.dart';

void main() {
  test('supabase/seed.sql sama dengan hasil tool/gen_seed.dart', () {
    final committed = File('supabase/seed.sql').readAsStringSync();
    expect(
      committed,
      buildSeedSql(),
      reason: 'Jalankan `dart run tool/gen_seed.dart` lalu commit seed.sql.',
    );
  });
}
