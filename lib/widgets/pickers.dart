import 'package:material_ui/material_ui.dart';

import '../core/di/service_locator.dart';

/// Pemilih tanggal tunggal untuk semua peran (teks tombol seragam).
/// [first] default hari ini menurut jam aplikasi.
Future<DateTime?> pickDate(
  BuildContext context, {
  required DateTime initial,
  DateTime? first,
  DateTime? last,
  String help = 'Pilih tanggal',
}) {
  final today = DateUtils.dateOnly(appNow());
  final f = first ?? today;
  return showDatePicker(
    context: context,
    initialDate: initial.isBefore(f) ? f : initial,
    firstDate: f,
    lastDate: last ?? DateTime(today.year + 1, 12, 31),
    helpText: help,
    cancelText: 'Batal',
    confirmText: 'Pilih',
  );
}
