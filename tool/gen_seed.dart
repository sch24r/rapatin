// Bangkitkan berkas seed: `flutter test tool/gen_seed.dart`
// (lewat flutter test karena backend dummy memakai pustaka Flutter).
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'seed_sql.dart';

void main() {
  test('bangkitkan seed', () {
    File('supabase/seed.sql').writeAsStringSync(buildSeedSql());
    File('supabase/seed_minimal.sql').writeAsStringSync(buildMinimalSeedSql());
    File('supabase/seed_no_qris.sql').writeAsStringSync(buildNoQrisSeedSql());
  });
}
