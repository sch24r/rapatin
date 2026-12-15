export 'clock_text.dart';

import 'package:flutter/services.dart';

/// Format angka ke Rupiah: 1027573 -> "Rp1.027.573".
String rupiah(int value, {bool withPrefix = true}) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write('.');
    buf.write(digits[i]);
  }
  return '${negative ? '−' : ''}${withPrefix ? 'Rp' : ''}$buf';
}

/// Format ringkas: 75000 -> "Rp75rb", 3490000 -> "Rp3,5 jt".
String rupiahShort(int value) {
  if (value >= 1000000) {
    final jt = value / 1000000;
    final s = jt
        .toStringAsFixed(jt.truncateToDouble() == jt ? 0 : 1)
        .replaceAll('.', ',');
    return 'Rp$s jt';
  }
  if (value >= 1000) return 'Rp${value ~/ 1000}rb';
  return 'Rp$value';
}

/// Ukuran file: 290816 -> "284 KB", 1572864 -> "1,5 MB".
String ukuranFile(int bytes) {
  if (bytes >= 1024 * 1024) {
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1).replaceAll('.', ',')} MB';
  }
  if (bytes >= 1024) return '${(bytes / 1024).round()} KB';
  return '$bytes B';
}

const namaHari = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'];
const namaBulan = [
  'Januari',
  'Februari',
  'Maret',
  'April',
  'Mei',
  'Juni',
  'Juli',
  'Agustus',
  'September',
  'Oktober',
  'November',
  'Desember',
];

/// "Sab, 21 Nov"
String tanggalPendek(DateTime d) =>
    '${namaHari[d.weekday - 1]}, ${d.day} ${namaBulan[d.month - 1].substring(0, 3)}';

/// "19.00"
String jam(int h) => '${h.toString().padLeft(2, '0')}.00';

/// "09.05"
String jamMenit(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';

/// "1.027.573" -> 1027573. Mengabaikan semua selain angka.
int? angkaDariTeks(String teks) {
  final d = teks.replaceAll(RegExp(r'[^0-9]'), '');
  return d.isEmpty ? null : int.parse(d);
}

/// Input nominal: hanya angka, otomatis diberi titik ribuan (1.027.573).
class RupiahInputFormatter extends TextInputFormatter {
  const RupiahInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final n = angkaDariTeks(newValue.text);
    if (n == null) return const TextEditingValue();
    final teks = rupiah(n, withPrefix: false);
    return TextEditingValue(
      text: teks,
      selection: TextSelection.collapsed(offset: teks.length),
    );
  }
}

/// "Sab, 21 Nov · 19.02"
String tanggalJam(DateTime d) => '${tanggalPendek(d)} · ${jamMenit(d)}';

/// "21 Nov"
String tanggalSingkat(DateTime d) =>
    '${d.day} ${namaBulan[d.month - 1].substring(0, 3)}';

/// Nama bulan dari tanggal: "Desember". [geser] untuk bulan lain (−1 = lalu).
String namaBulanDari(DateTime d, [int geser = 0]) =>
    namaBulan[(d.month - 1 + geser) % 12];

/// Sapaan sesuai jam: pagi (< 11), siang (< 15), sore (< 18), malam.
String salamWaktu(DateTime t) {
  final h = t.hour;
  if (h >= 4 && h < 11) return 'Selamat pagi';
  if (h >= 11 && h < 15) return 'Selamat siang';
  if (h >= 15 && h < 18) return 'Selamat sore';
  return 'Selamat malam';
}

/// "19.00–22.00"
String jamRentang(DateTime start, DateTime end) =>
    '${jamMenit(start)}–${jamMenit(end)}';

/// Rating satu desimal dengan koma: 4,8.
/// Tempat tanpa ulasan tampil "Baru", bukan angka 0,0.
String ratingLabel(double r, int count) => count == 0 ? 'Baru' : ratingText(r);

String ratingText(double r) => r.toStringAsFixed(1).replaceAll('.', ',');

/// "Budi Santoso" → "B*** S***". Sama dengan `mask_name()` di SQL.
String maskNama(String nama) {
  final kata = nama.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty);
  if (kata.isEmpty) return 'Pengguna';
  return kata.map((w) => '${String.fromCharCode(w.runes.first)}***').join(' ');
}
