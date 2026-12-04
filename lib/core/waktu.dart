import '../data/models.dart';

/// Jam acuan data contoh.
///
/// Semua tanggal demo dihitung relatif dari waktu app dibuka, jadi booking
/// "aktif" selalu di masa depan dan riwayat selalu di masa lalu, kapan pun
/// aplikasi didemokan. Nanti diganti data asli dari Supabase.
abstract final class Demo {
  static final DateTime sekarang = DateTime.now();

  static DateTime get hariIni =>
      DateTime(sekarang.year, sekarang.month, sekarang.day);

  /// Tanggal [selisih] hari dari hari ini (negatif = lalu).
  static DateTime hari(int selisih) =>
      DateTime(sekarang.year, sekarang.month, sekarang.day + selisih);

  /// Selisih hari kalender dari hari ini ke [d].
  static int selisihHari(DateTime d) =>
      DateTime(d.year, d.month, d.day).difference(hariIni).inDays;

  /// Waktu lunas contoh untuk booking yang sudah dibayar: sekitar 42 jam
  /// lalu, tapi tidak lebih dari 3 hari sebelum acara.
  static DateTime lunasContoh(Booking b) {
    final a = sekarang.subtract(const Duration(hours: 42, minutes: 18));
    final c = mulai(b).subtract(const Duration(hours: 72));
    return a.isBefore(c) ? a : c;
  }

  static DateTime mulai(Booking b) =>
      DateTime(b.tanggal.year, b.tanggal.month, b.tanggal.day, b.jamMulai);

  /// Batas pembatalan = MIN(lunas + 48 jam, mulai acara − 24 jam).
  static DateTime batasPembatalan(Booking b, DateTime lunas) {
    final a = lunas.add(const Duration(hours: 48));
    final c = mulai(b).subtract(const Duration(hours: 24));
    return a.isBefore(c) ? a : c;
  }
}
