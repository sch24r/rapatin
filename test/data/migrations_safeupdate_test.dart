import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Supabase (PostgREST) menjalankan pg-safeupdate: `UPDATE`/`DELETE` tanpa
/// `WHERE` ditolak (SQLSTATE 21000 "UPDATE requires a WHERE clause"), juga di
/// dalam fungsi RPC. Postgres uji lokal (Docker) tak memasangnya, jadi pgTAP
/// tak menangkap ini; tes statis ini yang menjaga.
void main() {
  test('tak ada UPDATE/DELETE tanpa WHERE di migrasi', () {
    final bad = <String>[];
    final files =
        Directory('supabase/migrations')
            .listSync()
            .whereType<File>()
            .where((f) => f.path.endsWith('.sql'))
            .toList()
          ..sort((a, b) => a.path.compareTo(b.path));
    final head = RegExp(
      r'\b(?:update\s+(?:only\s+)?[\w.]+(?:\s+(?:as\s+)?\w+)?\s+set\b|delete\s+from\s+[\w.]+)',
      caseSensitive: false,
    );
    // Sudah diterapkan di produksi; didefinisikan ulang dengan `where id` oleh
    // 20261209175707_payment_settings_where.sql (riwayat migrasi tak diubah).
    const digantikan = '20261201000004_rpc_admin.sql';
    for (final f in files) {
      // Buang komentar baris; bagian ` -- ` di dalam string tak dipakai di migrasi.
      final sql = f
          .readAsLinesSync()
          .map((l) => l.replaceFirst(RegExp(r'--.*$'), ''))
          .join('\n');
      for (final m in head.allMatches(sql)) {
        if (f.uri.pathSegments.last == digantikan &&
            m.group(0)!.contains('payment_settings')) {
          continue;
        }
        // `on conflict ... do update set` bukan UPDATE mandiri.
        final before = sql.substring(0, m.start).trimRight().toLowerCase();
        if (before.endsWith(' do') || before.endsWith('\ndo')) continue;
        var depth = 0;
        var hasWhere = false;
        var i = m.end;
        while (i < sql.length) {
          final c = sql[i];
          if (c == '(') depth++;
          if (c == ')') depth--;
          if (c == ';' && depth <= 0) break;
          if (depth == 0 &&
              sql.startsWith(RegExp(r'where\b', caseSensitive: false), i) &&
              !RegExp(r'\w').hasMatch(sql[i - 1])) {
            hasWhere = true;
            break;
          }
          i++;
        }
        if (!hasWhere) {
          final line = '\n'.allMatches(sql.substring(0, m.start)).length + 1;
          bad.add('${f.uri.pathSegments.last}:$line ${m.group(0)}');
        }
      }
    }
    expect(
      bad,
      isEmpty,
      reason: 'UPDATE/DELETE tanpa WHERE:\n${bad.join('\n')}',
    );
  });
}
