/// Konversi waktu WIB (Asia/Jakarta, UTC+7, tanpa DST).
///
/// Domain app memperlakukan semua `DateTime` sebagai jam dinding WIB
/// (lihat `business_clock.dart`). Supabase menyimpan `timestamptz` dan
/// mengirimnya sebagai UTC; repository Supabase wajib memakai fungsi ini di
/// batas baca/tulis supaya jam tidak bergeser 7 jam.
const wibOffset = Duration(hours: 7);

/// Instan (UTC atau lokal) → jam dinding WIB (DateTime tanpa zona).
DateTime wibDariInstan(DateTime t) {
  final u = t.toUtc().add(wibOffset);
  return DateTime(
    u.year,
    u.month,
    u.day,
    u.hour,
    u.minute,
    u.second,
    u.millisecond,
    u.microsecond,
  );
}

/// Jam dinding WIB → instan UTC (untuk ditulis ke `timestamptz`).
DateTime instanDariWib(DateTime w) => DateTime.utc(
  w.year,
  w.month,
  w.day,
  w.hour,
  w.minute,
  w.second,
  w.millisecond,
  w.microsecond,
).subtract(wibOffset);

/// Teks ISO-8601 UTC untuk dikirim ke backend.
String wibKeIso(DateTime w) => instanDariWib(w).toIso8601String();

/// Teks ISO dari backend → jam dinding WIB.
DateTime wibDariIso(String iso) => wibDariInstan(DateTime.parse(iso));
