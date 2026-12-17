import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:rapatin/core/policy/booking_policy.dart';
import 'package:rapatin/data/filter_pencarian.dart';

/// Angka kebijakan ada di Dart (UI/backend dummy) dan di SQL (sumber
/// kebenaran). Tes ini gagal bila salah satunya berubah sendirian.
void main() {
  final sql =
      (Directory('supabase/migrations').listSync().whereType<File>().toList()
            ..sort((a, b) => a.path.compareTo(b.path)))
          .map((f) => f.readAsStringSync())
          .join('\n');

  int terakhir(RegExp re) => int.parse(re.allMatches(sql).last.group(1)!);

  test('minimum sewa (Rp20.000) dan order per orang (Rp10.000) sama di SQL dan Dart', () {
    final sewa = terakhir(
      RegExp(r'min_room_rate (?:integer not null default|set default) (\d+)'),
    );
    final order = terakhir(
      RegExp(r'min_order_per_person integer not null default (\d+)'),
    );
    expect(BookingPolicy.minRoomRate, sewa);
    expect(BookingPolicy.minOrderPerPerson, order);
    expect(FilterPencarian.batasBawahOrder, order);
  });

  test('batas ganti rugi sama di SQL dan Dart', () {
    final re = RegExp(r'p_damages > (\d+)');
    for (final m in re.allMatches(sql)) {
      expect(int.parse(m.group(1)!), BookingPolicy.maxDamages);
    }
    expect(re.hasMatch(sql), isTrue);
    expect(
      RegExp(r'coalesce\(v_d\.damages_requested, (\d+)\)')
          .allMatches(sql)
          .map((m) => int.parse(m.group(1)!)),
      everyElement(BookingPolicy.maxDamages),
    );
  });

  test('tenggat bayar ganti rugi (hari) sama di SQL dan Dart', () {
    final hari = RegExp(r"damages_due_at = now\(\) \+ interval '(\d+) days'")
        .allMatches(sql)
        .map((m) => int.parse(m.group(1)!));
    expect(hari, isNotEmpty);
    expect(hari, everyElement(BookingPolicy.damagesPayDays));
  });

  test('tenggat tanggapan sengketa (jam) sama di SQL dan Dart', () {
    final jam = RegExp(r"opened_at \+ interval '(\d+) hours'")
        .allMatches(sql)
        .map((m) => int.parse(m.group(1)!));
    expect(jam, isNotEmpty);
    expect(jam, everyElement(BookingPolicy.disputePartnerRespondHours));
  });
}
