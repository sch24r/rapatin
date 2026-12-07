// Bangkitkan supabase/seed.sql: `dart run tool/gen_seed.dart`
import 'dart:io';

import 'seed_sql.dart';

void main() {
  File('supabase/seed.sql').writeAsStringSync(buildSeedSql());
  stdout.writeln('supabase/seed.sql diperbarui.');
}
