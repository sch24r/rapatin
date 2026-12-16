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
  bool Function(DateTime day)? selectable,
}) {
  final today = DateUtils.dateOnly(appNow());
  final f = first ?? today;
  var awal = initial.isBefore(f) ? f : initial;
  // showDatePicker mewajibkan tanggal awal bisa dipilih (mis. bukan hari tutup).
  for (var i = 0; i < 7 && selectable != null && !selectable(awal); i++) {
    awal = awal.add(const Duration(days: 1));
  }
  return showDatePicker(
    context: context,
    initialDate: awal,
    selectableDayPredicate: selectable,
    firstDate: f,
    lastDate: last ?? DateTime(today.year + 1, 12, 31),
    helpText: help,
    cancelText: 'Batal',
    confirmText: 'Pilih',
  );
}
